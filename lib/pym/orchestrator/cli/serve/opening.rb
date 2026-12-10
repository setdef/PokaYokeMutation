# frozen_string_literal: true

require "socket"
require_relative("../../failures/raised")
require_relative("not_listening")
require_relative("refusals")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Opening
          include Failures::Raised

          class InUse < NotListening
          end

          def initialize(addresses:, port:, server:, refusals:)
            @addresses = addresses
            @port = port
            @server = server
            @refusals = refusals
          end

          def servers
            # @type var servers: Array[TCPServer]
            servers = []
            collect(servers)
          rescue NotListening
            servers.each(&:close)
            raise
          end

          private def collect(servers)
            @addresses.each do |address|
              server = bind(address, port_for(servers))
              servers << server if server
            end
            servers
          end

          private def port_for(servers)
            # With port 0 the system chooses the first port, and every other
            # address takes the same one.
            servers.first&.local_address&.ip_port || @port
          end

          private def bind(address, port)
            @server.call(address, port)
          rescue Errno::EADDRNOTAVAIL, Errno::EAFNOSUPPORT
            # No interface of the computer has the address, as for an IPv6 address on a computer
            # without IPv6, or another computer's address, so the address is skipped.
            nil
          rescue SystemCallError, SocketError
            raise(refusal(address, port, rescued))
          end

          private def refusal(address, port, error)
            kind = error.is_a?(Errno::EADDRINUSE) ? InUse : NotListening
            kind.new(@refusals.of(address, port, error))
          end
        end
      end
    end
  end
end
