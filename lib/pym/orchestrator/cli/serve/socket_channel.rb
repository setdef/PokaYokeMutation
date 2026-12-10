# frozen_string_literal: true

require "socket"
require_relative("binder")
require_relative("connection")
require_relative("listening_line")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class SocketChannel
          HOST_ADDRESSES = lambda do |name|
            addresses = Addrinfo.getaddrinfo(name, nil, nil, :STREAM).map(&:ip_address)
            addresses.uniq
          end
          public_constant(:HOST_ADDRESSES)

          def initialize(address:, port:, stderr:, resolver: HOST_ADDRESSES)
            @address = address
            @port = port
            @stderr = stderr
            @resolver = resolver
          end

          def open(&)
            Connection.new(accepted).serve(&)
          end

          private def accepted
            listeners = listening
            begin
              @stderr.puts(ListeningLine.new(listeners.addresses))
              @stderr.flush
              listeners.accept
            ensure
              # Closed after one client, so that no other user of the computer, and no other
              # computer, can connect while it is served or after it has gone.
              listeners.close
            end
          end

          private def listening
            Binder.new(name: @address, port: @port, resolver: @resolver).listeners
          end
        end
      end
    end
  end
end
