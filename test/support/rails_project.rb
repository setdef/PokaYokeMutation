# frozen_string_literal: true

require_relative("../test_helper")
require_relative("locked_gems")
require_relative("runtime_process")
require_relative("whole_runs")

# A small Rails 8.1 app, written from strings as the files that a new app has
# for its tests, with a test class that Rails parallelizes and one that Rails
# isolates. The tests run it in processes of their own, with railties and the
# gems it needs at the versions that the bundle locks, and no network.
module RailsProject
  include RuntimeProcess
  include WholeRuns

  # The gems of the app's processes: `pym`'s own, and the ones
  # that a new Rails app's boot file and test helper load.
  APP_GEMS = [*LockedGems.needed, "railties", "bootsnap", "tzinfo-data"].freeze
  ENVIRONMENT = LockedGems.environment(APP_GEMS).freeze
  # The tests of the app, which print a line when each runs.
  TESTS = <<~RUBY
    require "test_helper"

    class PriceTest < ActiveSupport::TestCase
      parallelize_me!

      test "discounts a large amount" do
        puts("ran \#{name}")
        assert_equal(190, Price.discounted(200))
      end
    end

    class IsolatedPriceTest < ActiveSupport::TestCase
      include ActiveSupport::Testing::Isolation

      test "taxes an amount" do
        puts("ran \#{name}")
        assert_equal(110, Price.taxed(100))
      end
    end
  RUBY
  PRICE = <<~RUBY
    class Price
      def self.discounted(amount)
        amount - 10
      end

      def self.taxed(amount)
        amount + amount / 10
      end
    end
  RUBY
  private_constant(:APP_GEMS, :PRICE, :TESTS)
  public_constant(:ENVIRONMENT)

  # The IDs of the app's tests, by what each test class does.
  PARALLEL = "PriceTest#test_discounts_a_large_amount"
  ISOLATED = "IsolatedPriceTest#test_taxes_an_amount"
  public_constant(:ISOLATED, :PARALLEL)

  APPLICATION = <<~RUBY
    require_relative "boot"
    require "rails"

    module Shop
      class Application < Rails::Application
        config.load_defaults 8.1
        config.eager_load = false
      end
    end
  RUBY
  HELPER = <<~RUBY
    $stdout.sync = true
    ENV["RAILS_ENV"] ||= "test"
    require_relative "../config/environment"
    require "rails/test_help"

    ActiveSupport::TestCase.parallelize(workers: 2, threshold: 1)
  RUBY
  CONFIG = %(scope "app/**/*.rb"\nreporters json\npermit BlockStatement\n)
  # Runs the adapter on the app in a process of its own: loads the tests and
  # runs the ones with the IDs.
  CHOOSE = <<~RUBY
    require "pym/project_process/test_runners/minitest_runner"

    class Heard
      def poka_yoke_started(test) = puts("started \#{test.id}")
      def poka_yoke_finished(result) = puts("finished \#{result.poka_yoke.id} \#{result.status}")
    end

    Dir.chdir(%<root>s)
    runner = module PokaYokeMutation; ProjectProcess::TestRunners::MinitestRunner.new(Dir.pwd); end
    runner.load_poka_yokes
    runner.run(%<ids>s, bail: false, observer: Heard.new)
    exit!(0)
  RUBY
  # Bootsnap, set up with no cache to fill, which costs a start on Windows
  # several seconds. Bootsnap prepends its load_iseq whatever it caches.
  BOOTSNAP = <<~RUBY
    require "bootsnap"
    Bootsnap.setup(cache_dir: File.expand_path("../tmp/cache", __dir__), compile_cache_iseq: false,
                   compile_cache_yaml: false, load_path_cache: false)
  RUBY
  private_constant(:APPLICATION, :BOOTSNAP, :CHOOSE, :CONFIG, :HELPER)

  def rails_app(forkless: false)
    {
      "config/boot.rb": rails_boot(forkless),
      "config/application.rb": APPLICATION,
      "config/environment.rb": "require_relative \"application\"\nRails.application.initialize!\n",
      "app/models/price.rb": PRICE,
      "test/test_helper.rb": HELPER,
      "test/models/price_test.rb": TESTS,
      ".config/pym/config.kdl": CONFIG,
    }
  end

  # The app's boot file: Bootsnap's setup, after the take-away of fork when
  # the run has to take it away.
  def rails_boot(forkless)
    boot = removing_fork?(forkless) ? "require #{WITHOUT_FORK.inspect}\n" : ""
    "#{boot}#{BOOTSNAP}"
  end

  # Runs `pym verify` with the +flags+ on the files of +app+, with +env+ for
  # its processes, after the block, if given one, has run with the root of a
  # copy of the app. The block comes with +prepared_by+ (see shared_run).
  def rails_run(*flags, forkless: false, app: rails_app(forkless:), env: ENVIRONMENT, prepared_by: nil, &)
    requires = removing_fork?(forkless) ? [WITHOUT_FORK] : []
    shared_run(app, *flags, requires:, env:, prepared_by:, &)
  end

  # Whether the run has to take fork away, which a system with no fork has
  # done already, so that its run of a +forkless+ app is its run of any app.
  def removing_fork?(forkless)
    forkless && Process.respond_to?(:fork)
  end

  def rails_chosen(*ids)
    in_copy(rails_app) do |root|
      output, = run_program(format(CHOOSE, root: root.inspect, ids: ids.inspect), {}, gems: APP_GEMS)
      output.lines(chomp: true)
    end
  end
end
