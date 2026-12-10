# frozen_string_literal: true

require_relative "../skip"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Outcome < Data.define(:outcome)
            CLOSING = "%>"
            private_constant(:CLOSING)

            def site
              outcome.site unless closes?
            end

            def skip
              return outcome.skip unless closes?

              Skip.new(red_rabbit: outcome.red_rabbit, reason: :closes_tag)
            end

            private def closes?
              # An engine ends a tag at the first %> in it, so a switch that held
              # one would end the tag there.
              outcome.text.to_s.include?(CLOSING)
            end

            # @dynamic outcome
          end
        end
      end
    end
  end
end
