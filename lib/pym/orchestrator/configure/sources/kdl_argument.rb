# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlArgument
          QUOTED = /\A#*"/
          private_constant(:QUOTED)

          def initialize(entry)
            @value = entry.value
            @written = entry.to_s.lstrip
          end

          def quoted?
            QUOTED.match?(@written)
          end

          def plain
            KdlNode.plain(@value)
          end
        end
      end
    end
  end
end
