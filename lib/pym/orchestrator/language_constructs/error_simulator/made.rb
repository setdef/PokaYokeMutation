# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Made < Data.define(:red_rabbits, :ignored)
          def size
            red_rabbits.size + ignored.size
          end

          # @dynamic red_rabbits, ignored
        end
      end
    end
  end
end
