# frozen_string_literal: true

require "prism"
require_relative "heredoc"
require_relative "node_at_span"
require_relative "one_line"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class RedRabbitText
          def initialize(source, plain, node, syntax)
            @source = source
            @plain = plain
            @node = node
            @syntax = syntax
          end

          def text
            edited = edited_in_place
            on_one_line?(edited) ? edited : formatted
          end

          private def red_rabbit
            @plain.red_rabbit
          end

          private def edited_in_place
            location = @node.location
            start_offset = location.start_offset
            red_rabbit.edit(@source.byteslice(start_offset...(location.end_offset)).to_s, start_offset)
          end

          private def formatted
            parsed = @plain.parse(@source, @syntax)
            found = NodeAtSpan.find(parsed.value, @plain.inside)
            found && OneLine.of(found, parsed, @syntax)
          end

          private def on_one_line?(edited)
            # Ruby would read the body of a heredoc that the replacement opens from the lines below,
            # as it would for one that the edit leaves in place. Checking for "<<" also catches
            # every shift and append operator, which the formatted text handles as well.
            !edited.include?("\n") && !red_rabbit.replacement.include?("<<") && !heredoc_kept?
          end

          private def heredoc_kept?
            # The red rabbit's text sits on the opener's line, so Ruby would read
            # the body of a heredoc that the edit leaves in it from the lines
            # below, which are the body of the original branch's heredoc.
            @node.breadth_first_search { |inner| Heredoc.kept?(inner, red_rabbit) }
              .is_a?(Prism::Node)
          end
        end
      end
    end
  end
end
