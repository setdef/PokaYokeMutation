# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/escaping"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class PokaYokeLine
          def initialize(poka_yoke, outcomes, ink)
            @poka_yoke = poka_yoke
            @outcomes = outcomes
            @ink = ink
          end

          def to_s
            color, mark, state = @outcomes.of(@poka_yoke.id).style
            "#{@ink.paint(color, mark)} #{@ink.paint(:grey, label)} (#{state})"
          end

          private def label
            line = @poka_yoke.location&.start&.line
            [SharedKernel::Generic::Escaping.line(@poka_yoke.name), *("[line #{line}]" if line)].join(" ")
          end
        end
      end
    end
  end
end
