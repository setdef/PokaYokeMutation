# frozen_string_literal: true

require_relative("served_socket")
require_relative("test_addresses")
require "socket"

module PokaYokeMutation
  # What the tests of `pym serve socket`'s socket channel share: a resolver
  # that gives the loopback addresses that TestAddresses lists, in each order
  # that a system might give them, so that the tests don't depend on what
  # `localhost` resolves to where they run, and the ways to open the channel,
  # hold a port, and connect a client to one of its addresses.
  module ::SocketChannelCase
    CLI = Orchestrator::CLI
    private_constant(:CLI)

    include TestAddresses

    ADDRESSES = LISTENABLE
    UNREADABLE = "999.999.999.999"
    IN_USE = "Port %<port>s on localhost (%<address>s) is in use. Give a port that no other program listens on."
    private_constant(:ADDRESSES, :UNREADABLE, :IN_USE)

    # What the server did for a client that connected to one address: the
    # address that its end of the connection had, the port, and the line on
    # standard error.
    Served = Data.define(:address, :port, :line)
    private_constant(:Served)

    def orders
      [ADDRESSES, ADDRESSES.reverse].uniq
    end

    # Stands in for the system's resolver: gives the same addresses for any name.
    def names(addresses)
      -> (_name) { addresses }
    end

    def channel(resolver, port: 0, stderr: StringIO.new)
      CLI::Serve::SocketChannel.new(address: "localhost", port:, stderr: CLI::Terminal::Output.new(stderr), resolver:)
    end

    # What the server says when it can't open, for a name with these addresses.
    def refusal(addresses, port: 0)
      error = assert_raises(CLI::Serve::NotListening) { channel(names(addresses), port:).open { flunk } }
      error.message
    end

    def free?(address, port)
      TCPServer.new(address, port).close
      true
    rescue Errno::EADDRINUSE
      false
    end

    def refused?(address, port)
      TCPSocket.new(address, port).close
      false
    rescue Errno::ECONNREFUSED
      true
    end

    # Holds `address` on a port that every other address has free, and hands
    # the block that port.
    def holding(address, &)
      TCPServer.open(address, 0) do |held|
        port = held.addr[1]
        return yield(port) if (ADDRESSES - [address]).all? { |other| free?(other, port) }
      end
      holding(address, &)
    end

    # The addresses as the line on standard error writes them, with the port.
    def listening(addresses, port)
      written = addresses.map { |address| Addrinfo.tcp(address, port).inspect_sockaddr }
      written.join(" and ")
    end

    # Serves a client over each order of the addresses that the computer has,
    # with the address that the block adds that it doesn't have, and checks that
    # the line gives the addresses that listen alone and that none listens
    # once the client is served.
    def assert_skipped_in
      orders.each do |order|
        served = served_on(yield(order), order.first)

        assert_equal(
          ["Listening on #{listening(order, served.port)}. Any user of this computer can connect.", true],
          [served.line[/\A.*?connect\./], ADDRESSES.all? { |address| refused?(address, served.port) }]
        )
      end
    end

    # Opens the channel over `order` with port 0, connects a client to
    # `address` once the line is written, and gives what the server did.
    def served_on(order, address)
      stderr = ServedSocket::Announcing.new(proc { |port| TCPSocket.new(address, port).close })
      served = channel(names(order), stderr:).open { |input, _output| input.local_address.ip_address }
      Served.new(address: served, port: Integer(stderr.string[/:(\d+)\./, 1], 10), line: stderr.string)
    end
  end
end
