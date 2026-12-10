# frozen_string_literal: true

require_relative "permits/comment_text"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class ParsedFile < Data.define(:path, :result, :comments)
          def self.of(path, result)
            new(path:, result:, comments: Permits::CommentText.in(result))
          end

          # @dynamic path, result, comments
        end
      end
    end
  end
end
