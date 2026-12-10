# frozen_string_literal: true

require_relative "../test_helper"
require_relative "dashboard_server"
require_relative "locked_gems"
require "json"
require "net/http"
require "socket"

# A stand-in for the Stryker dashboard, in a process of its own on this
# computer's loopback address and nowhere else, so that no test reaches the
# network and no system asks to let a program listen on another address. One
# server answers every test of the run, and a test picks how it is answered
# by the first part of the path in its base URL, a +Scenario+: the server
# answers the PUT of /ok/api/reports/github.com/acme/shop/main as the
# scenario "ok" says. It
# records each request, and +requests+ lists those for one path.
module FakeDashboard
  Request = Data.define(:verb, :path, :headers, :body)
  LOOPBACK = Addrinfo.getaddrinfo("localhost", 0, Socket::AF_INET, Socket::SOCK_STREAM).first.ip_address
  LOCK = Mutex.new
  public_constant(:Request, :LOOPBACK)
  private_constant(:LOCK)

  def self.url(scenario)
    "http://#{LOOPBACK}:#{port}/#{scenario}"
  end

  def self.port
    LOCK.synchronize { @server ||= start }[:port]
  end

  def self.requests(path)
    answer = JSON.parse(Net::HTTP.get(URI("http://#{LOOPBACK}:#{port}/requests")), symbolize_names: true)
    answer.filter_map { |request| Request.new(**request) if request[:path] == path }
  end

  def self.unused_port
    TCPServer.open(LOOPBACK, 0) { |server| server.addr[1] }
  end

  def self.start
    process = DashboardServer.launch(LockedGems.environment, LOOPBACK)
    Minitest.after_run { stop(process) }
    { process:, port: Integer(process.gets, 10) }
  end

  def self.stop(process)
    Process.kill("KILL", process.pid)
    process.close
  end
  private_class_method(:start, :stop)
end
