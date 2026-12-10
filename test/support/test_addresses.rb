# frozen_string_literal: true

require_relative("../test_helper")
require "ipaddr"
require "socket"

# Addresses for the tests of `pym serve socket`, written as the numbers
# that they are, so that no test spells one out. Only the loopback addresses
# of LISTENABLE are ever listened on or connected to, so that no firewall asks
# about a program that listens on another: the tests read each of the others,
# or fail to bind it.
module TestAddresses
  LOOPBACK = IPAddr.ntop([Socket::INADDR_LOOPBACK].pack("N"))
  SECOND_LOOPBACK = IPAddr.ntop([Socket::INADDR_LOOPBACK + 1].pack("N"))
  IPV6_LOOPBACK = IPAddr.ntop([0, 0, 0, 1].pack("N4"))
  ANY = IPAddr.ntop([Socket::INADDR_ANY].pack("N"))
  # From the block that RFC 5737 sets aside for documentation, which no
  # computer holds.
  NOT_HERE = IPAddr.ntop([0xC0000201].pack("N"))
  # From the block that RFC 3849 sets aside for documentation.
  IPV6_ELSEWHERE = IPAddr.ntop([0x20010DB8, 0, 0, 1].pack("N4"))
  IPV6_ANY = "::"
  public_constant(:LOOPBACK, :SECOND_LOOPBACK, :IPV6_LOOPBACK, :ANY, :NOT_HERE, :IPV6_ELSEWHERE, :IPV6_ANY)

  # The loopback addresses that a test listens on and connects to, as the
  # system writes them. Windows Defender Firewall asks about a program that
  # listens on any address but 127.0.0.1, so Windows has that one alone, and
  # a computer with no IPv6 loopback has the IPv4 one alone too.
  def self.listenable(windows:, ipv6:)
    return [LOOPBACK] if windows || !ipv6

    [LOOPBACK, IPAddr.new(IPV6_LOOPBACK).to_s]
  end

  LISTENABLE = listenable(windows: Gem.win_platform?, ipv6: Socket.ip_address_list.any?(&:ipv6_loopback?)).freeze
  public_constant(:LISTENABLE)
end
