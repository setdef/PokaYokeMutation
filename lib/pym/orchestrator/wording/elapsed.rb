# frozen_string_literal: true

require_relative "quantity"

module PokaYokeMutation
  module Orchestrator
    module Wording
      class Elapsed
        MILLISECONDS_IN_SECOND = 1000
        SECONDS_IN_MINUTE = 60
        private_constant(:MILLISECONDS_IN_SECOND, :SECONDS_IN_MINUTE)

        def initialize(milliseconds)
          @minutes, @seconds = (milliseconds / MILLISECONDS_IN_SECOND).floor.divmod(SECONDS_IN_MINUTE)
        end

        def to_s
          parts = [Quantity.new(@seconds, "second")]
          parts.unshift(Quantity.new(@minutes, "minute")) if @minutes.positive?
          parts.join(" and ")
        end
      end
    end
  end
end
