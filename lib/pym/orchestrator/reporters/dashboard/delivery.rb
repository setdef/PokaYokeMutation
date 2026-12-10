# frozen_string_literal: true

require_relative("body")
require_relative("destination")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Delivery
          def initialize(settings, env)
            @destination = Destination.new(settings, env)
            @body = Body.new(settings)
          end

          def url
            @destination.url
          end

          def full?
            @body.full?
          end

          def body(report)
            @body.call(report)
          end
        end
      end
    end
  end
end
