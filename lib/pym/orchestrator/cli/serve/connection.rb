# frozen_string_literal: true

require_relative("../terminal/output")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Connection
          def initialize(socket)
            @socket = socket
          end

          def serve
            yield(@socket.binmode, Terminal::Output.new(@socket).binmode)
          ensure
            @socket.close
          end
        end
      end
    end
  end
end
