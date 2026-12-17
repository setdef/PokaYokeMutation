# frozen_string_literal: true

require_relative("../../support/fork_parent_serving")
require "pym/shared_kernel/protocol/run_messages/retire"

module PokaYokeMutation
  # How the parent that forks runs red rabbit tests in its workers, with a
  # script that reads each red rabbit test in place of each worker.
  class ForkParentWorkersTest < Minitest::Test
    include IsolationStandIns
    include ForkParentServing

    parallelize_me!

    # A worker that writes its process ID and that each red rabbit test ended,
    # for each that it reads, and hangs in a red rabbit test whose poka-yokes
    # include HANG, which the script spells in two parts, so that its own text,
    # which every red rabbit test's line holds, doesn't.
    WORKER = <<~RUBY.tr("\n", ";")
      $stdout.sync = true
      while (line = $stdin.gets)
        puts(%({"started":{"pid":\#{Process.pid}}}))
        sleep if line.include?("HA" + "NG")
        puts(%({"ended":true}))
      end
    RUBY
    HANG = "HANG"
    private_constant(:WORKER, :HANG)

    def worker_run(id, *more, timeout_ms: 30_000)
      sample_run(id, poka_yoke_ids: [WORKER, *more], timeout_ms:)
    end

    def pids(lines)
      started = lines.select { |line| line.dig(:message, :started) }
      started.map { |line| [line[:red_rabbit], line.dig(:message, :started, :pid)] }
    end

    def endings(lines)
      exited = lines.select { |line| line[:exited] }
      exited.map { |line| [line[:red_rabbit], line[:exited].slice(:exit_status, :signal, :timed_out)] }
    end

    def test_a_red_rabbit_test_that_its_worker_says_ended_ends_as_a_process_that_exits_cleanly
      lines, = served([worker_run(7)], lines: 4)

      assert_equal([[7, { exit_status: 0, signal: nil, timed_out: false }]], endings(lines))
    end

    def test_a_worker_runs_red_rabbit_tests_one_after_another_without_a_limit
      lines, = served([worker_run(7)], lines: 10, limit: 0, stages: [[4, [worker_run(8)]], [7, [worker_run(9)]]])

      assert_equal([7, 8, 9], pids(lines).map(&:first))
      assert_equal(1, pids(lines).to_h.values.uniq.size)
    end

    def test_a_worker_ends_after_its_limit_and_another_runs_the_next_red_rabbit_test
      lines, = served([worker_run(7)], lines: 10, limit: 2, stages: [[4, [worker_run(8)]], [7, [worker_run(9)]]])
      pid_of = pids(lines).to_h

      assert_equal([true, false], [pid_of[7] == pid_of[8], pid_of[8] == pid_of[9]])
    end

    def test_a_red_rabbit_test_past_its_time_limit_ends_its_worker_and_the_next_runs_in_another
      lines, = served([worker_run(7, HANG, timeout_ms: 300)], lines: 6, limit: 0, stages: [[3, [worker_run(8)]]])
      pid_of = pids(lines).to_h

      assert_equal([7, 8], endings(lines).map(&:first))
      assert_equal([true, false], [endings(lines).dig(0, 1, :timed_out), endings(lines).dig(1, 1, :timed_out)])
      refute_equal(pid_of[7], pid_of[8])
    end

    def test_the_parent_ends_the_waiting_workers_when_the_orchestrator_retires_them
      retire = SharedKernel::Protocol::RunMessages::Retire::LINE
      lines, = served([worker_run(7)], lines: 7, limit: 0, stages: [[4, [retire, worker_run(8)]]])
      pid_of = pids(lines).to_h

      refute_equal(pid_of[7], pid_of[8])
    end

    def test_a_worker_that_ended_while_it_waited_gives_way_to_another
      script = "$stdout.sync = true; $stdin.gets; puts(%({\"started\":{\"pid\":\#{Process.pid}}})); " \
        "puts(%({\"ended\":true})); sleep(0.1)"
      runs = [sample_run(7, poka_yoke_ids: [script])]
      lines, = served(runs, lines: 7, limit: 0, stages: [[4, [sample_run(8, poka_yoke_ids: [script])], 0.5]])

      assert_equal([7, 8], endings(lines).map(&:first))
      refute_equal(pids(lines).to_h[7], pids(lines).to_h[8])
    end
  end
end
