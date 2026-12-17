# frozen_string_literal: true

require_relative "../language_constructs/instrumenter/template/tags"
require_relative "herb_tag"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class HerbParse
        REASONS = {
          herb: "Herb can't read the template's tags: %<message>s",
          nul: "the template holds a NUL byte, after which Herb reads no tags",
        }.freeze
        Tags = LanguageConstructs::Instrumenter::Template::Tags
        private_constant(:REASONS, :Tags)

        def self.nul(text)
          bytes = text.b
          # Herb reads its input as a C string, so it stops at a NUL byte
          # without an error.
          offset = bytes.index("\0") or return
          Tags.unread(REASONS[:nul], bytes.byteslice(0, offset).to_s.count("\n") + 1)
        end

        def self.unread(error)
          Tags.unread(format(REASONS[:herb], message: error.message.delete_suffix(".")), error.location.start.line)
        end

        def initialize(result)
          @result = result
        end

        def tags
          error = @result.errors.first
          return HerbParse.unread(error) if error

          # With html: false and analyze: false, every ERB node is a child of
          # the document.
          erb = @result.value.children.filter_map { |node| HerbTag.of(node) }
          Tags.new(code: erb.filter_map(&:ruby), comments: erb.filter_map(&:comment))
        end
      end
    end
  end
end
