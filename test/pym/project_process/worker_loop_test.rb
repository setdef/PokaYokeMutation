# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/piped_tests"
require "pym/project_process/run_report"
require "pym/project_process/worker_loop"
require "stringio"

module PokaYokeMutation
  # What a forked worker does: it runs each red rabbit test that comes on its
  # pipe, with that red rabbit made active, writes each one's lines, and ends
  # with exit!. A StringIO stands in for the pipe, and a stand-in for Process
  # records the status in place of ending this process.
  class WorkerLoopTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    # Records the status that would end the process, and stops the loop there.
    class Exits
      attr_reader :code

      def exit!(code)
        @code = code
        throw(:exited)
      end
    end
    private_constant(:Exits)

    def looped(commands, runner)
      exits = Exits.new
      runtime = ProjectSideStandIns::Runtime.new
      output = StringIO.new
      catch(:exited) { worker(commands, runner, exits, runtime).call(ProjectProcess::RunReport.new(output)) }
      [output.string.lines.map { |line| JSON.parse(line).keys.first }, exits.code, runtime.active]
    end

    def worker(commands, runner, exits, runtime)
      ProjectProcess::WorkerLoop.new(runner, ProjectProcess::PipedTests.new(StringIO.new(commands)), exits, runtime)
    end

    def commands(*runs)
      runs.sum("") { |run| "#{run.to_json}\n" }
    end

    def test_each_red_rabbit_test_runs_with_its_red_rabbit_active_and_ends_in_its_own_line
      runner = ProjectSideStandIns::Runner.new
      runs = commands(sample_run(7, poka_yoke_ids: ["a"]), sample_run(8, poka_yoke_ids: ["b"]))
      kinds, code, active = looped(runs, runner)

      assert_equal(%w[started finished ended started finished ended], kinds)
      assert_equal([0, 8], [code, active])
      assert_equal([[:run, ["a"], true], [:run, ["b"], true]], runner.calls)
    end

    def test_a_red_rabbit_test_that_raises_ends_the_process_with_the_status_of_one_that_raised
      runner = ProjectSideStandIns::Runner.new
      runner.define_singleton_method(:run) { |*, **| raise(ArgumentError, "broken") }
      kinds, code, = looped(commands(sample_run(7), sample_run(8)), runner)

      assert_equal([%w[error], 1], [kinds, code])
    end
  end
end
