# frozen_string_literal: true

require_relative "../../instrumenter"
require_relative "comment_texts"
require_relative "tag"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Source
            NOT_A_LINE_BREAK = /[^\r\n]/n
            private_constant(:NOT_A_LINE_BREAK)

            attr_reader :text, :fault

            def self.of(text, tags)
              new(text:, tags: tags.code, comments: tags.comments, fault: tags.fault)
            end

            def initialize(text:, tags:, comments: [], fault: nil)
              @text = text
              @fault = fault
              @tags = tags.map { |range| Tag.of(range) }
              @comments = comments
              bytes = text.b
              @tags.reduce(0) { |acc, elem| elem.checked(bytes, acc) }
            end

            def ruby
              bytes = @text.b
              ruby = bytes.gsub(NOT_A_LINE_BREAK, " ")
              @tags.each { |tag| tag.copy(bytes, ruby) }
              ruby.force_encoding(@text.encoding)
            end

            def comments(result)
              starts = result.comments.map { |comment| comment.location.start_offset }
              CommentTexts.new(@text).at(@tags.flat_map { |tag| tag.comments(starts) } + @comments)
            end

            def in_one_tag?(stretch)
              @tags.any? { |tag| tag.holds?(stretch) }
            end

            def instrumenter(pool)
              Instrumenter.new(ruby, pool, method(:in_one_tag?))
            end

            # @dynamic text, fault
          end
        end
      end
    end
  end
end
