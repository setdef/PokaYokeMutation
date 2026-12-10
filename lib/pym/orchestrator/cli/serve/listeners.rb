# frozen_string_literal: true

require "socket"
require_relative("listening_address")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Listeners
          def initialize(servers)
            @servers = servers
          end

          def addresses
            @servers.map { |server| ListeningAddress.new(server.local_address) }
          end

          def accept
            IO.select(@servers).first.first.accept
          end

          def close
            @servers.each(&:close)
          end
        end
      end
    end
  end
end
