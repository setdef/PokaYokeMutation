# frozen_string_literal: true

require_relative("../../../../support/child_processes")
require_relative("../../../../support/real_time_server_processes")
require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/live_log/recipe"
require "pym/orchestrator/reporters/live_log/server_process"
require "pym/shared_kernel/protocol/live_log_link/loopback"

module PokaYokeMutation
  # Checks the report's server as the run starts, uses, and ends it: in a
  # process of its own, which takes the token on its input and ends with it.
  class LiveLogServerProcessTest < Minitest::Test
    parallelize_me!

    include ChildProcesses
    include RealTimeServerProcesses

    ServerProcess = Orchestrator::Reporters::LiveLog::ServerProcess
    LOOPBACK = SharedKernel::Protocol::LiveLogLink::LOOPBACK
    TOKEN = "t0k3n"
    private_constant(:ServerProcess, :LOOPBACK, :TOKEN)

    def answering(port)
      outside = Socket.ip_address_list.select { |address| address.ipv4? && !address.ipv4_loopback? }
      outside.map(&:ip_address).select { |address| answers?(address, port) }
    end

    def answers?(address, port)
      Socket.tcp(address, port, connect_timeout: 5).close
      true
    rescue SystemCallError
      false
    end

    def test_it_serves_the_page_for_the_token_and_sends_each_line_to_a_page_that_listens_until_it_stops
      with_page do |page|
        server = ServerProcess.start(page, TOKEN)
        events = TCPSocket.new(LOOPBACK, server.port)
        events.write("GET /#{TOKEN}/events HTTP/1.1\r\nHost: #{LOOPBACK}:#{server.port}\r\n\r\n")
        server.tell('{"id":"1","status":"Killed"}')
        server.stop

        assert_includes(read_all(events), "data: {\"id\":\"1\",\"status\":\"Killed\"}\n\nevent: finished\n")
      ensure
        events&.close
      end
    end

    def test_it_listens_on_no_address_of_the_computer_but_the_loopback
      with_page do |page|
        server = ServerProcess.start(page, TOKEN)

        assert_empty(answering(server.port))
      ensure
        server&.stop
      end
    end

    def test_a_server_that_ends_before_it_gives_its_port_fails_to_start
      with_page do |page|
        error = assert_raises(ServerProcess::Failure) { ServerProcess.start(page, TOKEN, ruby("exit")) }

        assert_equal("it ended before it listened", error.message)
      end
    end

    def test_a_server_that_gives_no_port_in_time_is_ended_and_fails_to_start
      with_page do |page|
        error = assert_raises(ServerProcess::Failure) do
          ServerProcess.start(page, TOKEN, ruby("$stdin.read", seconds: 0.2))
        end

        assert_equal("it didn't listen within 0.2 seconds", error.message)
      end
    end

    def test_a_server_that_outlives_its_input_is_killed
      script = "$stdin.gets; puts(1); $stdout.flush; trap(:TERM) {}; sleep"
      with_page do |page|
        server = ServerProcess.start(page, TOKEN, ruby(script))
        pid = server.pid
        server.stop(0.2)

        refute(running?(pid))
      end
    end

    def test_lines_for_a_server_that_has_ended_go_nowhere_and_raise_nothing
      script = "$stdin.gets; puts(1); $stdout.flush"
      with_page do |page|
        server = ServerProcess.start(page, TOKEN, ruby(script))
        server.stop

        assert_nil(server.tell("{}"))
        assert_nil(server.stop)
      end
    end
  end
end
