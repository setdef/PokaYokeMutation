# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/escaping"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class PokaYokesRan
          MOST = 3
          private_constant(:MOST)

          def initialize(red_rabbit, poka_yoke_names)
            @red_rabbit = red_rabbit
            @names = red_rabbit.controls.uniq.filter_map { |id| poka_yoke_names[id] }
          end

          def lines
            return [] unless @red_rabbit.falsely_accepted?
            return ["Ran this red rabbit through every poka-yoke."] if @red_rabbit.static?

            @names.empty? ? [] : ["Controls:", *shown, *more, ""]
          end

          private def shown
            @names.first(MOST).map { |name| "    #{SharedKernel::Generic::Escaping.line(name)}" }
          end

          private def more
            remaining.positive? ? ["  and #{remaining} more poka-yoke#{'s' if remaining > 1}"] : []
          end

          private def remaining
            @names.size - MOST
          end
        end
      end
    end
  end
end
