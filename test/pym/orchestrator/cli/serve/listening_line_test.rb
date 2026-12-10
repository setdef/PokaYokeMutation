# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/cli/serve/listening_address"
require "pym/orchestrator/cli/serve/listening_line"
require "socket"
require_relative("../../../../support/test_addresses")

module PokaYokeMutation
  # Checks the line that says where `pym serve socket` listens and who can
  # connect. None of these tests listens: an address is only read.
  class ServeListeningLineTest < Minitest::Test
    parallelize_me!

    include TestAddresses

    def loopbacks
      [LOOPBACK, SECOND_LOOPBACK, IPV6_LOOPBACK]
    end

    def elsewhere
      [ANY, NOT_HERE, IPV6_ANY, IPV6_ELSEWHERE]
    end

    # An IPv4 address in the form of an IPv6 one, which a socket of the second
    # kind listens on as the first kind's address.
    def mapped(address)
      IPAddr.new(address).ipv4_mapped.to_s
    end

    def line(address, port)
      lines([address], port)
    end

    def test_a_loopback_address_says_that_any_user_of_the_computer_can_connect
      loopbacks.each do |address|
        assert_includes(line(address, 4242), "Any user of this computer can connect.", address)
      end
    end

    def test_any_other_address_says_that_any_computer_that_reaches_it_can_connect
      elsewhere.each do |address|
        assert_includes(line(address, 4242), "Any computer that reaches this address can connect.", address)
      end
    end

    def test_an_address_of_the_first_kind_in_the_form_of_the_second_is_told_as_the_first_kind_is
      assert_includes(line(mapped(LOOPBACK), 4242), "Any user of this computer can connect.")
      assert_includes(line(mapped(NOT_HERE), 4242), "Any computer that reaches this address can connect.")
    end

    def test_the_line_gives_the_address_and_the_port_and_says_how_the_server_ends
      assert_equal(
        "Listening on #{NOT_HERE}:4242. Any computer that reaches this address can connect. " \
          "The first connection is served, and the server ends when it does.",
        line(NOT_HERE, 4242)
      )
    end

    def lines(addresses, port)
      listening = addresses.map { |address| Orchestrator::CLI::Serve::ListeningAddress.new(Addrinfo.tcp(address, port)) }
      Orchestrator::CLI::Serve::ListeningLine.new(listening).to_s
    end

    def test_the_line_names_every_address_that_the_socket_listens_on
      assert_equal(
        [
          "Listening on #{LOOPBACK}:4242 and [::1]:4242. Any user of this computer can connect. " \
            "The first connection is served, and the server ends when it does.",
          "Listening on #{LOOPBACK}:4242, #{SECOND_LOOPBACK}:4242, and [::1]:4242. " \
            "Any user of this computer can connect. The first connection is served, and the server ends when it does.",
        ],
        [lines([LOOPBACK, IPV6_LOOPBACK], 4242), lines([LOOPBACK, SECOND_LOOPBACK, IPV6_LOOPBACK], 4242)]
      )
    end

    def test_the_widest_address_says_who_can_connect
      assert_includes(
        lines([LOOPBACK, NOT_HERE], 4242),
        "Any computer that reaches one of these addresses can connect."
      )
    end

    def test_an_address_of_the_second_kind_has_its_brackets
      assert_includes(line(IPV6_LOOPBACK, 4242), "Listening on [::1]:4242.")
    end
  end
end
