# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module LeastIndentation
            TAB_STOP = 8
            WHITE_SPACE = /\A[ \t]*/
            BLANK_LINE = /\A[ \t]*\R?\z/
            private_constant(:TAB_STOP, :WHITE_SPACE, :BLANK_LINE)

            def self.of(text)
              widths = text.lines.grep_v(BLANK_LINE).map { |line| width(line[WHITE_SPACE].to_s) }
              widths.min || 0
            end

            def self.width(white_space)
              white_space.each_char.reduce(0) { |acc, elem| (elem == "\t") ? next_stop(acc) : acc + 1 }
            end
            private_class_method(:width)

            def self.next_stop(column)
              (((column / TAB_STOP) + 1) * TAB_STOP)
            end
            private_class_method(:next_stop)
          end
        end
      end
    end
  end
end
