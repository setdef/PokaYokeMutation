# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/cli/terminal/color"
require "pym/orchestrator/cli/terminal/output"
require "pym/orchestrator/cli/terminal/streams"
require "pym/orchestrator/cli/verify/assembler"
require "pym/orchestrator/configure/config"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"

module PokaYokeMutation
  # Runs a verification of the command in this process, with a pipeline that
  # records what it is given.
  module ::ShippedPipeline
    CLI = Orchestrator::CLI
    Configure = Orchestrator::Configure
    private_constant(:CLI, :Configure)

    # A Ruby that isn't the one that runs the suite, as the project's can be.
    RUBY = SharedKernel::Verification::Project::Ruby.new(path: "/opt/project-ruby/bin/ruby", version: "4.0.2")
    public_constant(:RUBY)

    # Stands in for PokaYokeMutation::Orchestrator::Verification: records what it was built with,
    # the project being that of its preparing, and returns 75.0 for
    # the miss rate.
    class Verification
      class << self
        attr_reader :built, :preparing, :config, :log, :target
      end

      def initialize(isolations, reporters, preparing:, log:)
        self.class.instance_variable_set(:@built, [preparing.project, isolations, reporters])
        self.class.instance_variable_set(:@preparing, preparing)
        self.class.instance_variable_set(:@log, log)
      end

      def call(config, target = nil)
        self.class.instance_variable_set(:@config, config)
        self.class.instance_variable_set(:@target, target)
        75.0
      end

      def discover(config, target)
        self.class.instance_variable_set(:@config, config)
        self.class.instance_variable_set(:@target, target)
        :found
      end
    end

    # Stands in for a terminal.
    class Terminal < StringIO
      def tty?
        true
      end
    end

    def config(**)
      Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", **)
    end

    def environment
      @environment ||= {}
    end

    # The streams of the command, each in the output that the command wraps it in.
    def streams_of(stdout, stderr)
      CLI::Terminal::Streams.new(CLI::Terminal::Output.of(stdout), CLI::Terminal::Output.of(stderr))
    end

    # The assembler that ships, for `root`, with the stand-in for its pipeline.
    def assembler_in(root, env: {})
      CLI::Verify::Assembler.new(root, env:, forks: true, pipeline: Verification)
    end

    def run_with(forks: true, stdout: StringIO.new, stderr: StringIO.new, color: CLI::Terminal::Color.new(false), **)
      find_ruby = -> (_search_path) { RUBY }
      assembler = CLI::Verify::Assembler.new("/project", env: environment, forks:, pipeline: Verification, find_ruby:)
      assembler.call(config(**), streams_of(stdout, stderr), color)
    end
  end
end
