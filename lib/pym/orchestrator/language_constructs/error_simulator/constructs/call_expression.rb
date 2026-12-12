# frozen_string_literal: true

require "prism"
require_relative "../../source_code/bodies"
require_relative "../edit"
require_relative "../load_time"
require_relative "../place"
require_relative "../sites"
require_relative "../visibility"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module CallExpression
            KEPT = [:freeze, *Visibility::NAMES].freeze
            private_constant(:KEPT)

            def self.name
              "CallExpression"
            end

            def self.edits(node, ancestors)
              return [] unless node.is_a?(Prism::CallNode) && removable?(node) && statement?(node, ancestors)

              [Edit.over(node.location, "nil")]
            end

            def self.removable?(call)
              !call.attribute_write? && !KEPT.include?(call.name) && !Sites.loader?(call) &&
                !Sites.type_signature?(call)
            end
            private_class_method(:removable?)

            def self.statement?(node, ancestors)
              # pym leaves alone a call whose value something reads, as StrykerJS
              # removes only a call that stands as a statement.
              place = Place.of(node, ancestors)
              owner = place.grandparent
              place.parent.is_a?(Prism::StatementsNode) &&
                (SourceCode::Bodies.owner?(owner) || LoadTime.owner?(owner))
            end
            private_class_method(:statement?)
          end
        end
      end
    end
  end
end
