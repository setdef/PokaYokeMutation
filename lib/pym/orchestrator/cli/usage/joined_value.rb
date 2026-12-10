# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class JoinedValue < Data.define(:joined, :short, :value, :long)
          def self.of(text, table)
            short = text[0, 2].to_s
            new(text, short, text.delete_prefix(short).delete_prefix("="), table.long_name(short))
          end

          def to_s
            "pym can't read a value joined to #{short}, as in #{joined}. " \
              "Give it as the next word, #{short} #{value}, or as #{long}=#{value}."
          end

          # @dynamic joined, short, value, long
        end
      end
    end
  end
end
