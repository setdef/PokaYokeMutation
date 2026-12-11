# frozen_string_literal: true

require_relative "../events"
require_relative "../wording/sentence_list"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class UnwrittenLogs
        WHOLE = %w[json html dashboard].freeze
        UNWRITTEN = "As green-rabbit-test-only is on, pym didn't write the %<logs>s."
        private_constant(:WHOLE, :UNWRITTEN)

        def initialize(names, log)
          @names = names & WHOLE
          @log = log
        end

        def call(event)
          @log.info(format(UNWRITTEN, logs:)) if event.is_a?(Events::RunEndedAtPlan) && @names.any?
        end

        private def logs
          return "log of the #{@names.first} reporter" if @names.one?

          "logs of the #{Wording::SentenceList.new(@names)} reporters"
        end
      end
    end
  end
end
