# frozen_string_literal: true

require_relative "../patterns/site"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module Regex
            def self.name
              "Regex"
            end

            def self.edits(node, ancestors)
              Patterns::Site.at(node, ancestors).flat_map(&:edits)
            end
          end
        end
      end
    end
  end
end
