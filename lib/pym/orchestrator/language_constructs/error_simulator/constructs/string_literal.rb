# frozen_string_literal: true

require_relative "../edit"
require_relative "../string_site"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module StringLiteral
            EMPTIED = '""'
            private_constant(:EMPTIED)

            FILLER = '"pym was here!"'
            private_constant(:FILLER)

            def self.name
              "StringLiteral"
            end

            def self.edits(node, ancestors)
              site = StringSite.of(node, ancestors)
              return [] unless site

              [Edit.over(node.location, site.empty? ? FILLER : EMPTIED)]
            end
          end
        end
      end
    end
  end
end
