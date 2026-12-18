# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/instrumentation"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "rbconfig"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # A project of its own for the tests of the stages that parse each file, make
  # its red rabbits, and instrument it, with two Ruby files, and the stages run on
  # its files.
  module ::InstrumentationProject
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    # The errors of two language constructs, so that the red rabbits stay the same as the
    # catalog grows.
    OPERATORS = [ErrorSimulator::Constructs::ArithmeticOperator, ErrorSimulator::Constructs::BooleanLiteral].freeze
    # The Ruby whose syntax the files are parsed with.
    RUBY = SharedKernel::Verification::Project::Ruby.new(path: RbConfig.ruby, version: "4.0.2")
    public_constant(:OPERATORS, :RUBY)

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

    def instrumented(
      paths = %w[lib/cart.rb lib/flag.rb],
      simulated_errors: OPERATORS,
      warnings: StringIO.new,
      templates: Orchestrator::Instrumentation::TemplateRefusal.new,
      **
    )
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1, **)
      project = SharedKernel::Verification::Project.new(root: @root, ruby: RUBY)
      log = Orchestrator::Log.new(warnings)
      Orchestrator::Instrumentation.new(project, config, simulated_errors, log:, templates:).call(paths)
    end
  end
end
