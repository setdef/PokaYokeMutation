# frozen_string_literal: true

require_relative("../test_helper")
require "pym/project_process/children"
require "pym/project_process/workers"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/protocol/run_messages/green_rabbit_test"

module PokaYokeMutation
  # The children of a parent that forks, with a stand-in for the forking that
  # starts, for each red rabbit test and the green rabbit test, a real Ruby
  # process that runs its script: the first poka-yoke ID of a red rabbit test.
  # The green rabbit test has no script, so its child just ends. A red rabbit
  # test without a poka-yoke ID has no script, and raises, so a red rabbit test
  # can't pass by taking the script of another.
  class ::ScriptedChildren < ProjectProcess::Children
    # What starts each child, once the children have said which run it is for.
    class Scripts
      def initialize(poka_yoke)
        @poka_yoke = poka_yoke
        @script = nil
        @commands = nil
      end

      def for_run(run)
        @script = run.is_a?(SharedKernel::Protocol::RunMessages::GreenRabbitTest) ? "exit!(0)" : script_of(run)
      end

      # What a worker does: the script, which reads +commands+ as its standard
      # input.
      def worker(commands)
        @commands = commands
        :worker
      end

      def start(_work)
        child, reader = @poka_yoke.scripted_child(@script, input: @commands)
        @commands = nil
        [child, reader, errors]
      end

      private def script_of(run)
        run.poka_yoke_ids.first || raise(ArgumentError, "The run has no script.")
      end

      private def errors
        reader, writer = IO.pipe
        writer.write("the child's standard error\n")
        writer.close
        SharedKernel::Generic::Processes::OutputPipe.new(reader)
      end
    end
    private_constant(:Scripts)

    # +test+ is the test that has +scripted_child+ (see IsolationStandIns).
    def initialize(poka_yoke, relay, limit: 1)
      scripts = Scripts.new(poka_yoke)
      super(ProjectProcess::Workers.new(scripts, limit) { |commands| scripts.worker(commands) }, relay)
      @scripts = scripts
    end

    def start(run, work)
      @scripts.for_run(run)
      super
    end

    def give(run)
      @scripts.for_run(run)
      super
    end
  end
end
