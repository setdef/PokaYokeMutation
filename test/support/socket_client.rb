# frozen_string_literal: true

require_relative("served_client")
require_relative("test_addresses")
require "socket"

# The client's end of `pym serve socket`: a ServedClient whose input and
# output are the one connection, so that hanging up ends only what the client
# writes, and the server's last messages can still be read.
class SocketClient < ServedClient
  # The only address that the tests listen on or connect to, so that no
  # firewall asks about a program that listens on another.
  LOOPBACK = TestAddresses::LOOPBACK
  public_constant(:LOOPBACK)

  # Connects to the server that listens on `port`.
  def self.connect(port)
    new(TCPSocket.new(LOOPBACK, port))
  end

  def initialize(socket)
    super(socket, socket)
    @socket = socket
  end

  # The port that the client is connected to.
  def port
    @socket.remote_address.ip_port
  end

  # Ends what the client writes, as a client that closes its connection does.
  def hang_up
    @socket.close_write
  end

  # Closes the connection so that the other end hears it break, not end, as
  # when the client's computer or program dies.
  def break_connection
    @socket.setsockopt(Socket::Option.linger(true, 0))
    @socket.close
  end

  # Closes the connection.
  def close
    @socket.close
  end
end
