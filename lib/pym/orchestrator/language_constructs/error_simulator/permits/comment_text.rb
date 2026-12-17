# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Permits
          class CommentText < Data.define(:text, :line)
            HASH = "#"
            private_constant(:HASH)

            def self.in(result)
              result.comments.map { |comment| of(comment.location) }
            end

            def self.of(location)
              read(location.slice, location.start_line)
            end

            def self.read(comment, line)
              new(text: comment.scrub.delete_prefix(HASH), line:)
            end

            # @dynamic text, line
          end
        end
      end
    end
  end
end
