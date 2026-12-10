# frozen_string_literal: true

require_relative("../../../../support/test_addresses")
require_relative("../../../../test_helper")
require "pym/orchestrator/cli/serve/binder"
require "pym/orchestrator/cli/serve/not_listening"
require "pym/orchestrator/cli/serve/socket_channel"

module PokaYokeMutation
  # Checks how `pym serve socket` opens the sockets of a name when the port is
  # 0 and another program holds the port that the system chose, on an address
  # after the first. Which program holds which port on a shared computer
  # can't be arranged, so the tests give the binder a stand-in that opens
  # sockets as a computer with those holders would.
  class ServeBinderTest < Minitest::Test
    parallelize_me!

    FIRST = "first"
    SECOND = "second"
    IN_USE = "Port %<port>s on localhost (second) is in use. Give a port that no other program listens on."
    private_constant(:FIRST, :SECOND, :IN_USE)

    # Stands in for a listening socket.
    Socket = Struct.new(:port, :closed) do
      def local_address
        Addrinfo.tcp(TestAddresses::LOOPBACK, port)
      end

      def close
        self.closed = true
      end
    end
    private_constant(:Socket)

    # Opens sockets as a computer would on which the system chooses ports in
    # turn from `chosen`, and another program holds each port of `held` on
    # SECOND.
    class Computer
      def initialize(chosen:, held:)
        @chosen = chosen.each
        @held = held
        @opened = []
      end

      def call(address, port)
        port = @chosen.next if port.zero?
        raise(Errno::EADDRINUSE) if address == SECOND && @held.include?(port)

        Socket.new(port).tap { |socket| @opened << socket }
      end

      # The ports of the sockets that are still open, and of the sockets that
      # are closed.
      def ports
        closed, open = @opened.partition(&:closed)
        [open.map(&:port), closed.map(&:port)]
      end

      def size
        @opened.size
      end
    end
    private_constant(:Computer)

    def test_a_port_that_the_system_chose_and_another_program_holds_on_a_later_address_is_given_up_for_another
      computer = Computer.new(chosen: [40_000, 40_001], held: [40_000])

      listen(computer)

      assert_equal([[40_001, 40_001], [40_000]], computer.ports)
    end

    def test_a_port_that_the_user_gave_and_another_program_holds_on_a_later_address_stops_the_server
      computer = Computer.new(chosen: [], held: [40_000])

      error = assert_raises(Orchestrator::CLI::Serve::NotListening) { listen(computer, port: 40_000) }

      assert_equal([format(IN_USE, port: 40_000), [[], [40_000]]], [error.message, computer.ports])
    end

    def test_when_every_port_that_the_system_chooses_is_held_on_a_later_address_the_server_stops_after_the_attempts
      attempts = Orchestrator::CLI::Serve::Binder::ATTEMPTS
      ports = (40_000..(attempts + 40_000)).to_a
      computer = Computer.new(chosen: ports, held: ports)

      error = assert_raises(Orchestrator::CLI::Serve::NotListening) { listen(computer) }

      assert_equal(
        [format(IN_USE, port: ports[attempts - 1]), attempts, ports.first(attempts)],
        [error.message, computer.size, computer.ports.last]
      )
    end

    private def listen(computer, port: 0)
      resolver = -> (_name) { [FIRST, SECOND] }
      Orchestrator::CLI::Serve::Binder.new(name: "localhost", port:, resolver:, server: computer).listeners
    end
  end
end
