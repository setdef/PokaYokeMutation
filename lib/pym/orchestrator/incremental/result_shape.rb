# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module ResultShape
        KINDS = {
          status_reason: [String, NilClass],
          rejected_by: [Array],
          controls: [Array],
          poka_yokes_completed: [Integer],
          duration_ms: [Integer, Float],
          static: [TrueClass, FalseClass],
        }.freeze
        WRONG = "the stored result of a red rabbit has %<member>s of another kind"
        IMPOSSIBLE = "the stored result of a red rabbit has a duration_ms that can't happen"
        private_constant(:KINDS, :WRONG, :IMPOSSIBLE)

        def self.check(result)
          wrong = KINDS.find { |member, kinds| !of_kind?(result.public_send(member), kinds) }
          raise(ArgumentError, format(WRONG, member: wrong.first)) if wrong
          raise(ArgumentError, IMPOSSIBLE) unless possible?(result.duration_ms)

          result
        end

        def self.possible?(duration)
          # JSON reads 1e999 as Infinity, which the reports can't write, and no
          # run takes a negative time.
          (0..Float::MAX).cover?(duration)
        end

        def self.of_kind?(value, kinds)
          kinds.any? { |kind| value.is_a?(kind) }
        end
      end
    end
  end
end
