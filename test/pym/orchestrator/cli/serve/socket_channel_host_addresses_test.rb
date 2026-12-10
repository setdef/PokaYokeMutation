# frozen_string_literal: true

require_relative("../../../../test_helper")
require "ipaddr"
require "pym/orchestrator/cli/serve/socket_channel"
require_relative("../../../../support/test_addresses")

module PokaYokeMutation
  # Checks the addresses that the system resolves a name to. Which addresses
  # `localhost` has differs between systems, so the test asks of them only what
  # every system's answer has.
  class ServeSocketChannelHostAddressesTest < Minitest::Test
    parallelize_me!

    include TestAddresses

    def test_an_address_resolves_to_itself_alone
      compact = IPAddr.new(IPV6_LOOPBACK).to_s

      assert_equal([[LOOPBACK], [compact], [ANY]], [LOOPBACK, IPV6_LOOPBACK, ANY].map { |address| resolve(address) })
    end

    def test_localhost_resolves_to_each_loopback_address_that_the_system_gives_once
      addresses = resolve("localhost")

      assert_equal(
        [true, true, true],
        [addresses.any?, addresses.uniq == addresses, addresses.all? { |address| IPAddr.new(address).loopback? }]
      )
    end

    def resolve(name)
      Orchestrator::CLI::Serve::SocketChannel::HOST_ADDRESSES.call(name)
    end
  end
end
