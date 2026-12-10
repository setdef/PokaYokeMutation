# frozen_string_literal: true

require_relative "change"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Anchor
            REPLACEMENTS = { bol: ["", '\A'], eol: ["", '\z'], bos: [""], eos: [""], eos_ob_eol: [""] }.freeze
            private_constant(:REPLACEMENTS)

            def self.of(expression)
              return [] unless expression.type == :anchor

              REPLACEMENTS.fetch(expression.token, []).map { |text| Change.of(expression, "Anchor", text) }
            end
          end
        end
      end
    end
  end
end
