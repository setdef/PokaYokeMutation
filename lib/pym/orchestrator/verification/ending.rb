# frozen_string_literal: true

require_relative "../events/run_aborted"
require_relative "../events/run_completed"
require_relative "../failures/raised"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Ending
        WITHOUT_POKA_YOKE = "pym didn't find a poka-yoke in the green rabbit test. As allow-empty is on, it ends the " \
          "verification without running red rabbits through poka-yokes or writing a log."
        private_constant(:WITHOUT_POKA_YOKE)

        def initialize(broadcast, log)
          @broadcast = broadcast
          @log = log
        end

        def completed(results)
          @broadcast.call(Events::RunCompleted.new(results:))
        end

        def without_poka_yoke
          @log.info(WITHOUT_POKA_YOKE)
        end

        def finishing
          # @type var results: Array[RedRabbitResult]
          results = []
          aborted(Failures::Raised.by { results = yield })
          results
        end

        private def aborted(error)
          return unless error

          # The error that stopped the verification is raised, not one that a reporter raised on
          # hearing of it.
          Failures::Raised.by { @broadcast.call(Events::RunAborted.new(error:)) }
          raise(error)
        end
      end
    end
  end
end
