# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Descent < Data.define(:lineages)
          def holders
            holder = lineages.rindex(&:holds?)
            return [] unless holder

            [statements_below(holder), lineages[holder]].filter_map { |lineage| lineage&.node }
          end

          private def statements_below(holder)
            lineages.drop(holder).reverse_each.find(&:holds_statements?)
          end

          # @dynamic lineages
        end
      end
    end
  end
end
