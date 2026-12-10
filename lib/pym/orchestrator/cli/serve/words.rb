# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Words
          SEPARATOR = "--"
          private_constant(:SEPARATOR)

          def initialize(words)
            @words = words
            @split = words.index(SEPARATOR) || words.size
          end

          def channel
            @words.take(@split)
          end

          def verify
            @words.drop(@split + 1)
          end
        end
      end
    end
  end
end
