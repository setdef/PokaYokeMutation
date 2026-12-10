# frozen_string_literal: true

require "prism"
require_relative "../construction"
require_relative "../edit"
require_relative "changes"
require_relative "compilable"
require_relative "literal"
require_relative "options"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          class Site < Data.define(:node, :text, :options)
            def self.at(node, ancestors)
              case node
              when Prism::RegularExpressionNode, Prism::MatchLastLineNode
                [new(node:, text: node.content, options: Options.of_literal(node))]
              when Prism::StringNode, Prism::InterpolatedStringNode
                argument(node, ancestors)
              else
                []
              end
            end

            def edits
              Patterns::Changes.of(text, options).filter_map do |change|
                changed = change.applied_to(text)
                edit(changed, change.description) if Compilable.pattern?(changed, options)
              end
            end

            def self.argument(node, ancestors)
              arguments = Construction.arguments_given_first(node, ancestors, :Regexp)
              options = Options.of_arguments(arguments) if arguments
              text = plain_text(node)
              (options && text) ? [new(node:, text:, options:)] : []
            end
            private_class_method(:argument)

            def self.plain_text(node)
              # A heredoc of several lines is an interpolated string of one string
              # for each line.
              return node.unescaped if node.is_a?(Prism::StringNode)

              parts = node.parts
              texts = parts.filter_map { |part| part.unescaped if part.is_a?(Prism::StringNode) }
              texts.join if node.heredoc? && texts.size == parts.size
            end
            private_class_method(:plain_text)

            private def edit(changed, description)
              Literal.of(node, changed, description)
            end

            # @dynamic node, text, options
          end
        end
      end
    end
  end
end
