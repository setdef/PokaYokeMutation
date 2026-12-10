# frozen_string_literal: true

require_relative "fixtures/lean_ruby"
require_relative "fixtures/polling"
require_relative "support/dashboard_server"
require_relative "support/fake_dashboard"
require_relative "support/locked_gems"
require "socket"

# test/support/dashboard_server.rb: the server that stands in for the
# dashboard ends with the process that started it, though that process is
# killed and so runs no at_exit block.
class DashboardServerTest < Minitest::Test
  parallelize_me!

  ADDRESS = FakeDashboard::LOOPBACK
  # Starts the server in the way that DashboardServer.launch does, prints the
  # server's process ID and its port, and runs on until it is killed.
  PARENT = <<~RUBY.freeze
    server = IO.popen([*#{LeanRuby::COMMAND.inspect}, "-e", ARGV.fetch(0), ARGV.fetch(1)], "r+")
    puts(server.pid, server.gets)
    $stdout.flush
    sleep
  RUBY
  private_constant(:ADDRESS, :PARENT)

  def test_the_server_ends_when_the_process_that_started_it_is_killed
    IO.popen(LockedGems.environment, [*LeanRuby::COMMAND, "-e", PARENT, DashboardServer::SERVER, ADDRESS]) do |parent|
      server = Integer(parent.gets, 10)
      port = Integer(parent.gets, 10)
      Process.kill("KILL", parent.pid)
      Process.wait(parent.pid)

      assert(ends?(port), "The server still answers on port #{port} after the process that started it ended")
    ensure
      end_server(server)
    end
  end

  def test_the_server_ends_when_the_process_that_started_it_lets_go_of_it
    DashboardServer.launch(LockedGems.environment, ADDRESS).tap do |server|
      pid = server.pid
      port = Integer(server.gets, 10)
      server.close_write

      assert(ends?(port), "The server still answers on port #{port} after its standard input closed")
    ensure
      end_server(pid)
      server.close
    end
  end

  private def ends?(port)
    Polling.within?(30) { refused?(port) }
  end

  private def refused?(port)
    Socket.tcp(ADDRESS, port, connect_timeout: 1, &:close)
    false
  rescue SystemCallError
    true
  end

  private def end_server(pid)
    Process.kill("KILL", pid) if pid
  rescue Errno::ESRCH
    nil
  end
end
