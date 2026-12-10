# frozen_string_literal: true

require_relative "../../instrumenter"
require_relative "tag"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Source
            NOT_A_LINE_BREAK = /[^\r\n]/n
            private_constant(:NOT_A_LINE_BREAK)

            attr_reader :text

            def initialize(text:, tags:)
              @text = text
              @tags = tags.map { |range| Tag.of(range) }
              bytes = text.b
              @tags.reduce(0) { |acc, elem| elem.checked(bytes, acc) }
            end

            def ruby
              bytes = @text.b
              ruby = bytes.gsub(NOT_A_LINE_BREAK, " ")
              @tags.each { |tag| tag.copy(bytes, ruby) }
              ruby.force_encoding(@text.encoding)
            end

            def in_one_tag?(stretch)
              @tags.any? { |tag| tag.holds?(stretch) }
            end

            def instrumenter(pool)
              Instrumenter.new(ruby, pool, method(:in_one_tag?))
            end

            # @dynamic text
          end
        end
      end
    end
  end
end
