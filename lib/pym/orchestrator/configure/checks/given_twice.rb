# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class GivenTwice
          def initialize(settings)
            @settings = settings
          end

          def to_a
            written = @settings.map(&:written)
            ways = written.uniq.one? ? times : "twice, as #{written.join(' and as ')}"
            ["#{@settings.first.mention} is given #{ways}. Give it once."]
          end

          private def times
            count = @settings.size
            (count == 2) ? "twice" : "#{count} times"
          end
        end
      end
    end
  end
end
