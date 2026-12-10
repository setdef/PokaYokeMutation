# frozen_string_literal: true

require "socket"
require_relative("../../failures/raised")
require_relative("listeners")
require_relative("not_listening")
require_relative("opening")
require_relative("refusals")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Binder
          include Failures::Raised

          OPEN = -> (address, port) { TCPServer.new(address, port) }
          ATTEMPTS = 5
          public_constant(:OPEN, :ATTEMPTS)

          def initialize(name:, port:, resolver:, server: OPEN)
            @name = name
            @port = port
            @resolver = resolver
            @server = server
          end

          def listeners
            addresses = resolved
            servers = opened(addresses)
            raise(NotListening, refusals.none(addresses)) if servers.empty?

            Listeners.new(servers)
          end

          private def refusals
            Refusals.new(name: @name, port: @port)
          end

          private def resolved
            @resolver.call(@name)
          rescue SocketError
            raise(NotListening, refusals.unresolved(rescued))
          end

          private def opened(addresses)
            tries = 0
            begin
              tries += 1
              Opening.new(addresses:, port: @port, server: @server, refusals:).servers
            rescue Opening::InUse
              # With port 0, the system chose the port, so it can choose another. A port given with
              # --port isn't pym's to change.
              retry if @port.zero? && tries < ATTEMPTS
              raise
            end
          end
        end
      end
    end
  end
end
