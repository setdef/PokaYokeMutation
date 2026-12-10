# frozen_string_literal: true

require_relative("../../../../support/socket_channel_case")

module PokaYokeMutation
  # Checks that `pym serve socket` listens on every address that a name
  # resolves to and that the computer has, with one port, or on none, and
  # serves the first client that connects to any of them, and stops when any
  # of them has its port in use.
  class ServeSocketChannelTest < Minitest::Test
    parallelize_me!

    include SocketChannelCase

    def test_a_port_held_on_any_one_address_of_a_name_stops_the_server_and_leaves_the_others_free
      orders.each do |order|
        ADDRESSES.each do |held|
          holding(held) do |port|
            assert_equal(
              [format(IN_USE, port:, address: held), true],
              [refusal(order, port:), (ADDRESSES - [held]).all? { |other| free?(other, port) }]
            )
          end
        end
      end
    end

    def test_an_address_that_the_system_refuses_for_another_reason_stops_the_server_with_the_systems_words
      # No address has four numbers above 255, so the system can't read it, which
      # is neither a port in use nor an address that the computer lacks.
      message = refusal([*ADDRESSES, UNREADABLE])

      port = Integer(message[/port (\d+): /, 1], 10)

      assert_equal("Can't listen on localhost (#{UNREADABLE}), port #{port}: ", message[/\A.*port \d+: /])
    end

    def test_a_name_that_has_no_address_stops_the_server_with_the_systems_words
      error = assert_raises(Orchestrator::CLI::Serve::NotListening) { channel(-> (_name) { raise(SocketError, "getaddrinfo: Name or service not known") }, port: 4242).open { flunk } }

      assert_equal("Can't listen on localhost, port 4242: getaddrinfo: Name or service not known.", error.message)
    end

    def test_with_port_0_the_first_address_chooses_the_port_and_the_line_gives_it_for_every_address
      orders.each do |order|
        served = served_on(order, order.first)

        assert_equal(
          "Listening on #{listening(order, served.port)}. Any user of this computer can connect.",
          served.line[/\A.*?connect\./]
        )
      end
    end

    def test_a_client_that_connects_to_any_address_is_served_and_then_no_address_takes_another
      orders.each do |order|
        ADDRESSES.each do |address|
          served = served_on(order, address)

          assert_equal([address, true], [served.address, ADDRESSES.all? { |other| refused?(other, served.port) }])
        end
      end
    end
  end
end
