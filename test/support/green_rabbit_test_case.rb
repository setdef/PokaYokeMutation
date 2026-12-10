# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/verification/red_rabbit_test"
require "tmpdir"

module PokaYokeMutation
  # The green rabbit test through an isolation adapter that runs it, with real project
  # processes, in a small Minitest project of its own. A test class that
  # includes it says which adapter with +green_rabbit_test_isolation+.
  module ::GreenRabbitTestCase
    # Red rabbit 1 changes a constant's value, so its switch runs while the
    # file loads. Red rabbit 2 changes a method that a poka-yoke calls.
    LIBRARY = <<~RUBY
      module Shop
        RATE = (::PokaYokeMutation::Active.id == 1 ? 3 : (::PokaYokeMutation::Active.hit(1); 2))

        def self.total(price) = (::PokaYokeMutation::Active.id == 2 ? price : (::PokaYokeMutation::Active.hit(2); price * RATE))
      end
    RUBY
    # Notes each load of the tests in the project's file "loads".
    HELPER = <<~RUBY
      require "minitest"
      require "shop"
      File.open(File.join(__dir__, "..", "loads"), "a") { |file| file.puts("loaded") }
    RUBY
    private_constant(:HELPER, :LIBRARY)

    def setup
      super
      @root = Dir.mktmpdir("pym-green-rabbit-test-")
      @cache = Dir.mktmpdir("pym-cache-")
    end

    def teardown
      [@root, @cache].compact.each { |folder| FileUtils.remove_entry(folder) }
      super
    end

    def write(path, source)
      file = File.join(@root, path)
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, source)
      file
    end

    def project(poka_yokes, path = "test/shop_test.rb")
      library = write("lib/shop.rb", LIBRARY)
      SharedKernel::Protocol::Cache.write(@cache, { library => LIBRARY })
      write("test/test_helper.rb", HELPER)
      write(path, "require \"test_helper\"\n\nclass ShopTest < Minitest::Test\n#{poka_yokes}\nend\n")
    end

    def started(poka_yokes, minutes, path: "test/shop_test.rb", **)
      project(poka_yokes, path)
      config = limited_config(minutes, **)
      isolation = green_rabbit_test_isolation(@cache, @root)
      isolation.start(config)
      begin
        yield(isolation, config)
      ensure
        isolation.stop
      end
    end

    def limited_config(minutes, **)
      Orchestrator::Configure::Config.new(
        scope: ["lib/**/*.rb"],
        test_runner: "minitest",
        green_rabbit_test_timeout_minutes: minutes,
        **
      )
    end

    def green_rabbit_test(poka_yokes, minutes: 5, **)
      started(poka_yokes, minutes, **) { |isolation, config| isolation.green_rabbit_test(config) }
    end

    def green_rabbit_test_and_red_rabbit_test
      statuses = []
      started("  def test_total = assert_equal(20, Shop.total(10))", 5) do |isolation, config|
        isolation.green_rabbit_test(config)
        isolation.run_all([runtime_run]) { |result| statuses << result.status }
      end
      [statuses, File.readlines(File.join(@root, "loads")).size]
    end

    def runtime_run
      edit = { construct_name: "ArithmeticOperator", start_offset: 0, end_offset: 1, replacement: "price" }
      red_rabbit = SharedKernel::Verification::RedRabbit.new(id: 2, file: "lib/shop.rb", **edit)
      run = { static: false, poka_yoke_ids: %w[ShopTest#test_total], timeout_ms: 60_000 }
      SharedKernel::Verification::RedRabbitTest.new(red_rabbit:, controls: run[:poka_yoke_ids], **run)
    end

    def test_the_green_rabbit_test_finds_the_static_bucket_of_the_load_and_each_tests_bucket
      poka_yokes = "  def test_total = assert_equal(20, Shop.total(10))\n  def test_rate = assert_equal(2, Shop::RATE)"
      found = green_rabbit_test(poka_yokes)

      assert_equal([1], found.static_bucket)
      assert_equal([[], [2]], found.buckets.values_at("ShopTest#test_rate", "ShopTest#test_total"))
      assert_equal(%w[passed passed], found.results.map(&:status))
    end

    PLUGIN_TESTS = "plugins/cart/test/shop_test.rb"
    TOTAL = "  def test_total = assert_equal(20, Shop.total(10))"
    private_constant(:PLUGIN_TESTS, :TOTAL)

    def test_the_green_rabbit_test_loads_the_test_files_that_minitest_test_files_names
      found = green_rabbit_test(TOTAL, path: PLUGIN_TESTS, minitest_test_files: ["plugins/*/test/*_test.rb"])

      assert_equal(["ShopTest#test_total"], found.results.map { |result| result.poka_yoke.id })
    end

    def test_the_green_rabbit_test_loads_only_the_test_files_that_minitest_test_files_names
      found = green_rabbit_test(TOTAL, minitest_test_files: ["plugins/*/test/*_test.rb"])

      assert_empty(found.results)
    end

    def test_a_test_file_outside_the_default_files_is_not_loaded_when_minitest_test_files_is_not_given
      found = green_rabbit_test(TOTAL, path: PLUGIN_TESTS)

      assert_empty(found.results)
    end

    def test_a_test_that_fails_with_no_red_rabbit_active_fails_the_green_rabbit_test
      error = assert_raises(Orchestrator::Isolation::GreenRabbitTestError) { green_rabbit_test("  def test_total = assert_equal(25, Shop.total(10))") }

      assert_includes(error.message, "the poka-yoke ShopTest#test_total rejected your unchanged code")
    end

    def test_a_green_rabbit_test_past_its_limit_fails_with_the_option_that_sets_it
      error = assert_raises(Orchestrator::Isolation::GreenRabbitTestError) { green_rabbit_test("  def test_slow = sleep(30)", minutes: 0.005) }

      assert_includes(error.message, "--green-rabbit-test-timeout-minutes")
    end
  end
end
