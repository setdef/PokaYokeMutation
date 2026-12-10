# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Escaping
        CONTROL = /[[:cntrl:]]/
        OTHER_THAN_LINE_BREAK = /(?!\r?\n)[[:cntrl:]]/
        private_constant(:CONTROL, :OTHER_THAN_LINE_BREAK)

        def self.control?(char)
          CONTROL.match?(char)
        end

        def self.line(text)
          shown(text, CONTROL)
        end

        def self.lines(text)
          shown(text, OTHER_THAN_LINE_BREAK)
        end

        def self.shown(text, pattern)
          text.to_s.dup.force_encoding(Encoding::UTF_8).scrub.gsub(pattern) { |char| char.dump[1..-2].to_s }
        end
        private_class_method(:shown)
      end
    end
  end
end
