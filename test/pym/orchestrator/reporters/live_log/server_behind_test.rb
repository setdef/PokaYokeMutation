# frozen_string_literal: true

require_relative("../../../../fixtures/lean_ruby")
require_relative("../../../../support/child_processes")
require_relative("../../../../support/real_time_server_processes")
require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/live_log/server_process"
require "timeout"

module PokaYokeMutation
  # Checks that the run never waits for the report's server, and what it does
  # with one that falls behind: the lines wait in the run's memory, a server
  # that leaves too many unread is ended, and the lines that wait reach the
  # server before it ends.
  class LiveLogServerBehindTest < Minitest::Test
    parallelize_me!

    include ChildProcesses
    include RealTimeServerProcesses

    ServerProcess = Orchestrator::Reporters::LiveLog::ServerProcess
    TOKEN = "t0k3n"
    STOPPED_READING = "$stdin.gets; puts(1); $stdout.flush; sleep"
    private_constant(:ServerProcess, :TOKEN, :STOPPED_READING)

    def test_a_server_that_reads_nothing_never_holds_up_the_lines_for_it
      with_page do |page|
        server = ServerProcess.start(page, TOKEN, ruby(STOPPED_READING))
        Timeout.timeout(5) { 300.times { server.tell("x" * 1023) } }
        server.stop(0.2)

        refute(running?(server.pid))
      end
    end

    def test_a_server_that_falls_too_far_behind_is_ended_and_fails
      with_page do |page|
        server = ServerProcess.start(page, TOKEN, ruby(STOPPED_READING))
        error = assert_raises(ServerProcess::Failure) { server.tell("x" * ((64 * 1024 * 1024) + 1)) }

        assert_equal("it fell too far behind, with 64 MiB of results waiting for it", error.message)
        refute(running?(server.pid))
      end
    end

    def reading_late(counts)
      "$stdin.gets; puts(1); $stdout.flush; sleep(0.5); File.write(#{counts.dump}, $stdin.read.bytesize.to_s)"
    end

    def test_every_line_that_waited_for_the_server_reaches_it_before_it_ends
      with_page do |page|
        counts = File.join(File.dirname(page), "counts")
        server = ServerProcess.start(page, TOKEN, ruby(reading_late(counts)))
        300.times { server.tell("x" * 1023) }
        server.stop

        assert_equal(300 * 1024, Integer(File.read(counts), 10))
      end
    end

    def test_a_server_given_no_time_to_end_is_killed
      with_page do |page|
        server = ServerProcess.start(page, TOKEN, ruby("$stdin.gets; puts(1); $stdout.flush; $stdin.read; sleep"))
        server.stop(0.0)

        refute(running?(server.pid))
      end
    end

    def server_whose_process_is_gone
      pid = Process.spawn(*LeanRuby::COMMAND, "-e", "exit")
      Process.wait(pid)
      output, input = IO.pipe
      ServerProcess.new(pid, Orchestrator::ProcessControl::ChildPipes.new(input, output), Orchestrator::ProcessControl::LineQueue.new(input))
    end

    def test_a_server_whose_process_is_gone_is_abandoned_without_a_signal_that_finds_nothing
      server = server_whose_process_is_gone

      assert_raises(ServerProcess::Failure) { server.tell("x" * ((64 * 1024 * 1024) + 1)) }
    end
  end
end
