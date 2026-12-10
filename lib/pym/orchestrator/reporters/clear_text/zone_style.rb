# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class ZoneStyle
          def initialize(yellow:, red:)
            @yellow = yellow
            @red = red
          end

          def color(miss_rate)
            miss_rate ? zone(miss_rate) : :grey
          end

          def zone(miss_rate)
            return :green unless miss_rate.over?(@yellow)

            miss_rate.over?(@red) ? :red : :yellow
          end
        end
      end
    end
  end
end
