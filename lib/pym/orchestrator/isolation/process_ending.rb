# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/timer"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ProcessEnding < Data.define(:messages, :ending, :subject, :consequence, :progress)
        UNSTARTED = "%<subject>s didn't start a poka-yoke within %<seconds>d seconds%<consequence>s."
        private_constant(:UNSTARTED)

        def self.of_green_rabbit_test(messages, ending)
          new(messages:, ending:, subject: "The green rabbit test's process", consequence: "", progress: "")
        end

        def self.of_run(run, messages, ending)
          progress = " after #{messages.results.size} of the red rabbit's #{run.poka_yoke_ids.size} controls finished"
          consequence = ", so pym can't tell whether a control rejects the red rabbit"
          new(messages:, ending:, subject: "The red rabbit test's process", consequence:, progress:)
        end

        def to_s
          # The end of standard error last, where a crash's report usually is.
          [messages.error || ended, ending.errors.chomp].reject(&:empty?).join("\n")
        end

        private def ended
          return unstarted if ending.timed_out

          poka_yoke = messages.unfinished
          during = poka_yoke ? ", while #{poka_yoke.id} ran" : ""
          "#{subject} #{ending.description}#{progress}#{during}."
        end

        private def unstarted
          format(UNSTARTED, subject:, seconds: SharedKernel::Generic::Processes::Timer::START_SECONDS, consequence:)
        end

        # @dynamic messages, ending, subject, consequence, progress
      end
    end
  end
end
