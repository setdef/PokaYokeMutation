# frozen_string_literal: true

require_relative("../mistake")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class ListenAddress
          DEFAULT = "localhost"
          BRACKETS = /\A\[(.*)\]\z/
          EMPTY = "The flag --address takes a host name or an address."
          private_constant(:DEFAULT, :BRACKETS, :EMPTY)

          def initialize(given)
            @given = given
          end

          def to_s
            # pym shows an IPv6 address in brackets on standard error, and only some systems'
            # resolvers take it back with them, so the brackets go.
            text = String(@given || DEFAULT)
            name = text[BRACKETS, 1] || text
            raise(Mistake, EMPTY) if name.empty?

            name
          end
        end
      end
    end
  end
end
