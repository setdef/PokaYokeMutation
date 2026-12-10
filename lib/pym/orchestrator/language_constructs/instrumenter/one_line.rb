# frozen_string_literal: true

require "prism"
require_relative "in_place"
require_relative "line_join"
require_relative "node_at_span"
require_relative "refract_text"
require_relative "span"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class OneLine
          def self.of(node, parsed, syntax)
            new(node, parsed, syntax).line
          end

          def initialize(node, parsed, syntax)
            @node = node
            @parsed = parsed
            @syntax = syntax
            @formatted = RefractText.new(node).to_s
          end

          def line
            joined = LineJoin.of(@formatted, @syntax)
            joined.b if joined && same?(joined)
          end

          private def same?(joined)
            again = written_in_place(joined)
            # refract adds a pair of parentheses to an endless range each time it writes one, so the
            # joined line can write to more than the lines did. The lines, parsed and written once
            # more, allow for that.
            again ? (again == @formatted || again == written_in_place(@formatted)) : false
          end

          private def written_in_place(text)
            found = found_in_place(text)
            RefractText.new(found).to_s if found.is_a?(Prism::Node)
          end

          private def found_in_place(text)
            # The text is parsed in the file, in place of the node, so that code that needs its
            # surroundings, such as yield in a method or retry in a rescue, parses as it does there.
            result = @syntax.parse(InPlace.of(@node, @parsed, text))
            start_offset = @node.location.start_offset
            found = NodeAtSpan.find(result.value, Span.new(start_offset:, end_offset: start_offset + text.bytesize))
            found if result.success?
          end
        end
      end
    end
  end
end
