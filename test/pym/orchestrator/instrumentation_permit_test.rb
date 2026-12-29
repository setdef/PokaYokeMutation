# frozen_string_literal: true

require_relative("../../support/suites_ruby")
require_relative("../../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/instrumentation"
require "pym/orchestrator/log"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # Checks that the stages that find red rabbits and instrument them report the
  # red rabbits of a permitted language construct as Ignored, with no switch.
  class InstrumentationPermitTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    # The errors of two language constructs, so that the red rabbits stay the same as the
    # catalog grows.
    OPERATORS = [ErrorSimulator::Constructs::ArithmeticOperator, ErrorSimulator::Constructs::BooleanLiteral].freeze
    private_constant(:OPERATORS)

    def setup
      @root = Dir.mktmpdir("pym-instrumentation-")
      write("lib/cart.rb", "def total(a, b) = a + b\n")
      write("lib/flag.rb", "def on = true\n")
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def write(name, source)
      path = File.join(@root, name)
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, source)
    end

    def instrumented(paths = %w[lib/cart.rb lib/flag.rb], simulated_errors: OPERATORS, **)
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1, **)
      project = SharedKernel::Verification::Project.new(root: @root, ruby: SuitesRuby::RUBY)
      Orchestrator::Instrumentation.new(project, config, simulated_errors, log: Orchestrator::Log.new(StringIO.new)).call(paths)
    end

    def ids_and_names(red_rabbits)
      red_rabbits.map { |red_rabbit| [red_rabbit.id, red_rabbit.construct_name] }
    end

    def test_a_permitted_language_constructs_red_rabbits_get_no_switch_and_the_status_ignored_with_the_reason
      found = instrumented(permit: ["BooleanLiteral"])

      assert_equal([[1, "ArithmeticOperator"]], ids_and_names(found.red_rabbits))
      assert_equal(
        [[2, "Ignored", 'Ignored under a deviation permit: the permit option lists "BooleanLiteral".']],
        found.unrun.map { |result| [result.red_rabbit.id, result.status, result.status_reason] }
      )
    end

    def test_a_permitted_language_constructs_file_keeps_its_original_source
      found = instrumented(permit: ["BooleanLiteral"])

      assert_equal("def on = true\n", found.cached.sources[File.join(@root, "lib/flag.rb")])
    end

    def test_the_ignored_red_rabbits_of_a_file_use_ids_of_the_run_too
      write("lib/a_flag.rb", "def off = false\n")
      found = instrumented(%w[lib/a_flag.rb lib/cart.rb], permit: ["BooleanLiteral"])

      assert_equal([2], found.red_rabbits.map(&:id))
      assert_equal([1], found.unrun.map { |result| result.red_rabbit.id })
    end

    def test_a_permitted_language_constructs_red_rabbit_does_not_keep_a_call_from_being_removed
      write("lib/notice.rb", "def notify(log)\n  log.push(\"saved\")\n  log\nend\n")
      simulated_errors = [ErrorSimulator::Constructs::CallExpression, ErrorSimulator::Constructs::StringLiteral]
      kept = instrumented(["lib/notice.rb"], simulated_errors:)
      permitted = instrumented(["lib/notice.rb"], simulated_errors:, permit: ["StringLiteral"])

      assert_equal(%w[StringLiteral], kept.red_rabbits.map(&:construct_name))
      assert_equal(%w[CallExpression], permitted.red_rabbits.map(&:construct_name))
      assert_equal(%w[StringLiteral], permitted.unrun.map { |result| result.red_rabbit.construct_name })
    end
  end
end
