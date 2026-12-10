# frozen_string_literal: true

require "prism"
require_relative "../edit"
require_relative "least_indentation"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Heredoc
            def self.edit(node, changed, description)
              written = body(node, changed)
              return unless written

              span = span(node)
              Edit.new(start_offset: span.begin, end_offset: span.end, replacement: written, description:)
            end

            def self.span(node)
              # The body lies on the lines after the opener, as one string for each
              # line when the heredoc has several.
              locations = node.is_a?(Prism::StringNode) ? [node.content_loc] : node.parts.map(&:location)
              (locations.first.start_offset)...(locations.last.end_offset)
            end
            private_class_method(:span)

            def self.body(node, changed)
              opening = node.opening.to_s
              return raw(opening, changed) if opening.include?("'")

              written = escaped(changed)
              takes_indentation_off?(opening, written) ? spaced(written) : written
            end
            private_class_method(:body)

            def self.raw(opening, changed)
              # Ruby counts every space but an escaped one as indentation, and the
              # body of a heredoc that quotes its terminator can't hold escapes.
              changed unless takes_indentation_off?(opening, changed)
            end
            private_class_method(:raw)

            def self.takes_indentation_off?(opening, written)
              opening.start_with?("<<~") && LeastIndentation.of(written).positive?
            end
            private_class_method(:takes_indentation_off?)

            def self.escaped(text)
              # Each line is escaped as a double-quoted string escapes it.
              text.lines.sum("") { |line| "#{line.chomp.inspect[1...-1]}#{line[/\n\z/]}" }
            end
            private_class_method(:escaped)

            def self.spaced(written)
              written.gsub(/^ /) { "\\s" }
            end
            private_class_method(:spaced)
          end
        end
      end
    end
  end
end
