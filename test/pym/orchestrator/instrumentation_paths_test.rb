# frozen_string_literal: true

require_relative("../../support/suites_ruby")
require_relative("../../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/instrumentation"
require "pym/orchestrator/log"
require "pym/orchestrator/plan"
require "pym/shared_kernel/verification/green_rabbit_test_result"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # Checks that the instrumentation gives the plan each file's absolute path
  # by its name, so that the plan can tell the red rabbits of a file that
  # loaded before the loader's hook, which the green rabbit test names by its
  # absolute path.
  class InstrumentationPathsTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    # The errors of two language constructs, so that the red rabbits stay the same as the
    # catalog grows.
    OPERATORS = [ErrorSimulator::Constructs::ArithmeticOperator, ErrorSimulator::Constructs::BooleanLiteral].freeze
    private_constant(:OPERATORS)

    def setup
      @root = Dir.mktmpdir("pym-instrumentation-")
      FileUtils.mkdir_p(File.join(@root, "lib"))
      File.binwrite(File.join(@root, "lib/cart.rb"), "def total(a, b) = a + b\n")
      File.binwrite(File.join(@root, "lib/flag.rb"), "def on = true\n")
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def instrumented(paths = %w[lib/cart.rb lib/flag.rb])
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1)
      project = SharedKernel::Verification::Project.new(root: @root, ruby: SuitesRuby::RUBY)
      Orchestrator::Instrumentation.new(project, config, OPERATORS, log: Orchestrator::Log.new(StringIO.new)).call(paths)
    end

    def test_each_file_has_its_absolute_path_under_its_name_from_the_root
      expected = %w[lib/cart.rb lib/flag.rb].to_h { |name| [name, File.join(@root, name)] }

      assert_equal(expected, instrumented.paths)
    end

    def test_no_file_has_no_path
      assert_empty(instrumented([]).paths)
    end

    def test_the_plan_ignores_the_red_rabbits_of_a_file_that_loaded_before_the_hook_by_its_absolute_path
      ready = instrumented.planned(Orchestrator::Plan.new(loaded_before_hook(File.join(@root, "lib/flag.rb")), config))

      assert_equal([[2, "Ignored"], [1, "NoControls"]], ready.unrun.map { |each| [each.red_rabbit.id, each.status] })
    end

    private def loaded_before_hook(*files)
      SharedKernel::Verification::GreenRabbitTestResult.new(
        results: [],
        buckets: {},
        static_bucket: [],
        files_loaded_in_poka_yokes: [],
        duration_ms: 0.0,
        files_loaded_before_hook: files
      )
    end

    private def config
      Orchestrator::Configure::Config.new(scope: [], test_runner: "minitest")
    end
  end
end
