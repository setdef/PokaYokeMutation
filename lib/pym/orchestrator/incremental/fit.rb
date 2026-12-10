# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Fit
        STORED = %w[Rejected FalselyAccepted Timeout].freeze
        private_constant(:STORED)

        def initialize(run, result)
          @run = run
          @result = result
        end

        def fits?
          same? && STORED.include?(@result.status) && rejected? && completed?
        end

        private def same?
          [@result.red_rabbit, @result.static, @result.controls] == [@run.red_rabbit, @run.static, @run.controls]
        end

        private def rejected?
          # A red rabbit test stops at the first poka-yoke that fails, so that
          # poka-yoke alone rejected the red rabbit.
          # @type var rejections: Array[Array[String]]
          rejections = (@result.status == "Rejected") ? @run.poka_yoke_ids.zip : [[]]
          rejections.include?(@result.rejected_by)
        end

        private def completed?
          (0..(@run.poka_yoke_ids.size)).cover?(@result.poka_yokes_completed)
        end
      end
    end
  end
end
