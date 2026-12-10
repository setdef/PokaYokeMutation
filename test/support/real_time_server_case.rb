# frozen_string_literal: true

require_relative("../test_helper")
require_relative("manual_clock")
require "pym/live_log_server/server"
require "pym/live_log_server/site"
require "pym/shared_kernel/protocol/live_log_link/loopback"
require "pym/shared_kernel/protocol/live_log_link/token"

module PokaYokeMutation
  # A report's server in this process, on a real socket of the loopback
  # interface, which a test steps by hand, and the browsers that connect to it.
  module ::RealTimeServerCase
    Token = SharedKernel::Protocol::LiveLogLink::Token
    private_constant(:Token)

    TOKEN = "t0k3n"
    LOOPBACK = SharedKernel::Protocol::LiveLogLink::LOOPBACK
    public_constant(:TOKEN, :LOOPBACK)

    def setup
      super
      @listener = TCPServer.new(LOOPBACK, 0)
      @port = @listener.local_address.ip_port
      @from_run, @run = IO.pipe
      @clock = ManualClock.new
      @server = LiveLogServer::Server.new(@listener, @from_run, site(@port), clock: @clock)
      @sockets = []
    end

    def teardown
      @sockets.each(&:close)
      @server.close
      [@from_run, @run].each { |pipe| pipe.close unless pipe.closed? }
      super
    end

    def site(port, page: "<p>report</p>")
      LiveLogServer::Site.new(token: Token.new(TOKEN), host: "#{LOOPBACK}:#{port}", page:)
    end

    def socket
      TCPSocket.new(LOOPBACK, @port).tap { |each| @sockets << each }
    end

    def connect(target, host: "#{LOOPBACK}:#{@port}")
      socket.tap { |each| each.write("GET #{target} HTTP/1.1\r\nHost: #{host}\r\n\r\n") }
    end

    # Steps the server until the socket has received `until_text` or has ended.
    def heard(socket, until_text)
      text = +""
      50.times do
        @server.step(0.02)
        chunk = socket.read_nonblock(65_536, exception: false)
        text << chunk if chunk.is_a?(String)
        return text if chunk.nil? || text.include?(until_text)
      end
      text
    end
  end
end
