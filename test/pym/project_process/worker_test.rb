# frozen_string_literal: true

require_relative("../../support/isolation_stand_ins")
require "pym/project_process/worker"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/generic/processes/room"

module PokaYokeMutation
  # The fork parent's side of a worker, with a real Ruby process that runs a
  # script in the worker's place, so it runs on every system.
  class WorkerTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    def worker(script)
      child, results = scripted_child(script)
      errors, written = IO.pipe
      written.close
      commands, reading = IO.pipe.reverse
      reading.close
      started = [child, results, SharedKernel::Generic::Processes::OutputPipe.new(errors)]
      ProjectProcess::Worker.new(started, commands, 0, SharedKernel::Generic::Processes::Room.new(0) { nil })
    end

    # A worker that has ended can't read the red rabbit test, and its reap ends
    # the red rabbit test.
    def test_a_worker_that_has_ended_is_given_a_red_rabbit_test_without_a_raise
      ended = worker("exit!(4)")
      ended.give(sample_run(7)) { nil }
      ended.take([]) until ended.done?

      assert_equal(4, ended.finish.last.exit_status)
    end

    # A worker that ended its pipe without ending can end at any moment, so the
    # parent looks again soon.
    def test_a_worker_whose_pipe_ended_is_looked_at_again_soon
      closed = worker("$stdout.reopen(File::NULL); sleep")
      closed.give(sample_run(7)) { nil }
      closed.take(closed.outputs) until closed.outputs.empty?

      assert_operator(closed.wake_in, :<=, SharedKernel::Generic::Processes::Timer::POLL_SECONDS)
    ensure
      closed&.stop
    end

    def test_a_worker_given_no_red_rabbit_test_has_none_to_finish
      idle = worker("sleep")

      assert_raises(ArgumentError) { idle.finish }
    ensure
      idle&.stop
    end
  end
end
