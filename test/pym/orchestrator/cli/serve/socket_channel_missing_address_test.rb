# frozen_string_literal: true

require_relative("../../../../support/socket_channel_case")

# Checks that `pym serve socket` skips an address of a name that the
# computer doesn't have, as long as it listens on another, and stops when it
# has none of them.
class ServeSocketChannelMissingAddressTest < Minitest::Test
  parallelize_me!

  include SocketChannelCase

  def test_when_the_computer_has_none_of_the_addresses_the_server_stops_and_names_them
    assert_equal(
      [
        "Can't listen on localhost, port 4242: the computer has none of #{NOT_HERE} and #{IPV6_ELSEWHERE}.",
        "Can't listen on localhost, port 4242: the computer doesn't have #{NOT_HERE}.",
      ],
      [refusal([NOT_HERE, IPV6_ELSEWHERE], port: 4242), refusal([NOT_HERE], port: 4242)]
    )
  end

  def test_a_port_in_use_on_a_working_address_still_stops_the_server_when_another_address_is_missing
    ADDRESSES.each do |held|
      holding(held) do |port|
        assert_equal(
          [format(IN_USE, port:, address: held), true],
          [refusal([NOT_HERE, *ADDRESSES], port:), (ADDRESSES - [held]).all? { |other| free?(other, port) }]
        )
      end
    end
  end

  def test_an_address_that_the_computer_doesnt_have_is_skipped_when_it_comes_before_one_that_it_has
    assert_skipped_in { |order| [NOT_HERE, *order] }
  end

  def test_an_address_that_the_computer_doesnt_have_is_skipped_when_it_comes_after_one_that_it_has
    assert_skipped_in { |order| [*order, NOT_HERE] }
  end
end
