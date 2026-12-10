# frozen_string_literal: true

require_relative("../mistake")
require_relative("listen_address")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class SocketOptions
          PORTS = (0..65_535)
          NO_PORT = "pym serve socket needs --port, the port to listen on: a whole number from 0 to 65535."
          BAD_PORT = "The flag --port takes a whole number from 0 to 65535."
          private_constant(:PORTS, :NO_PORT, :BAD_PORT)

          def initialize(options)
            @options = options
          end

          def on(channels)
            port = whole_port
            channels.socket(ListenAddress.new(@options["address"]).to_s, port)
          end

          private def whole_port
            port = @options.fetch("port") { raise(Mistake, NO_PORT) }
            return port if port.is_a?(Integer) && PORTS.cover?(port)

            raise(Mistake, BAD_PORT)
          end
        end
      end
    end
  end
end
