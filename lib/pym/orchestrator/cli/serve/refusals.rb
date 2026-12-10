# frozen_string_literal: true

require_relative("../../wording/sentence_list")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Refusals
          IN_USE = "Port %<port>s on %<address>s is in use. Give a port that no other program listens on."
          REFUSED = "Can't listen on %<address>s, port %<port>s: %<why>s."
          NONE = "Can't listen on %<name>s, port %<port>s: the computer has none of %<addresses>s."
          NOT_HAVE = "Can't listen on %<name>s, port %<port>s: the computer doesn't have %<addresses>s."
          private_constant(:IN_USE, :REFUSED, :NONE, :NOT_HAVE)

          def initialize(name:, port:)
            @name = name
            @port = port
          end

          def unresolved(error)
            format(REFUSED, address: @name, port: @port, why: error.message)
          end

          def of(address, port, error)
            where = { address: label(address), port: }
            case error
            when Errno::EADDRINUSE then format(IN_USE, **where)
            else format(REFUSED, **where, why: error.message)
            end
          end

          def none(addresses)
            text = addresses.one? ? NOT_HAVE : NONE
            format(text, name: @name, port: @port, addresses: Wording::SentenceList.new(addresses).to_s)
          end

          private def label(address)
            return @name if address == @name

            "#{@name} (#{address})"
          end
        end
      end
    end
  end
end
