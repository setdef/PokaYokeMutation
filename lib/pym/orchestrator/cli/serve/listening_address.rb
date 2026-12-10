# frozen_string_literal: true

require "ipaddr"

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class ListeningAddress
          def initialize(address)
            @address = address
          end

          def to_s
            @address.inspect_sockaddr
          end

          def loopback?
            # An IPv4 address written as an IPv6 one reaches the same interface.
            IPAddr.new(@address.ip_address.sub(/%.*/, "")).native.loopback?
          end
        end
      end
    end
  end
end
