# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require_relative("../../../../support/watch_stand_ins")
require "pym/project_process/child_watch"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/generic/processes/watches"

module PokaYokeMutation
  # What the fork parent's set of watches leaves when one watch fails: every
  # other watch stays where `stop` ends it, and `stop` ends every watch before
  # the first error leaves. Stand-ins stand for the processes, on the test's
  # clock, so a failure can come from any step.
  class WatchesCleanupTest < Minitest::Test
    include IsolationStandIns
    include WatchStandIns

    parallelize_me!

    def past_time(failing)
      processes = [scripted_process, scripted_process]
      processes.first.define_singleton_method(failing) { |*| raise(ThreadError, "the first") }
      set = SharedKernel::Generic::Processes::Watches.new
      processes.each_with_index do |made, index|
        timer = SharedKernel::Generic::Processes::Timer.new(300, clock:)
        set.add(ProjectProcess::ChildWatch.new(index, made, made.reader, timer, ended_errors) { nil })
      end
      clock.advance(301)
      [set, processes]
    end

    def test_a_watch_whose_finish_raises_leaves_every_other_watch_for_stop_to_end
      set, processes = past_time(:status)

      assert_raises(ThreadError) { set.wait([]) }
      set.stop

      assert_predicate(processes.last, :killed?)
    end

    def test_stop_ends_every_watch_and_then_raises_the_first_error
      set, processes = past_time(:stop)
      error = assert_raises(ThreadError) { set.stop }

      assert_equal(["the first", true], [error.message, processes.last.killed?])
    end

    def test_stop_closes_the_pipe_and_raises_when_stopping_the_process_raises
      made = scripted_process
      made.define_singleton_method(:stop) { raise(ThreadError, "the stop") }
      watch = ProjectProcess::ChildWatch.new(:one, made, made.reader, SharedKernel::Generic::Processes::Timer.new(300, clock:), ended_errors) { nil }

      assert_raises(ThreadError) { watch.stop }
      assert_predicate(made.reader, :closed?)
    end
  end
end
