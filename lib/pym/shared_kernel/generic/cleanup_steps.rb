# frozen_string_literal: true

require "English"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module CleanupSteps
        def self.every(steps, &)
          # Every step runs, whatever an earlier one raised, and the first error
          # leaves once the last has run. Which exceptions count as a step's
          # error is the caller's choice: whatever the block doesn't catch ends
          # the steps at once.
          errors = steps.filter_map(&)
          raise(errors.first) if errors.any?

          nil
        end

        def self.run(*steps)
          every(steps) { |step| failure(step) }
        end

        def self.stop_all(members)
          run(*members.map { |member| -> { member.stop } })
        ensure
          # Emptied however the stops end, so a signal that cut them short
          # leaves nothing that a later stop would reach a second time.
          members.clear
        end

        def self.failure(step)
          step.call
          nil
        rescue
          # A signal is no StandardError, so it ends the cleanup at once.
          $ERROR_INFO
        end
        private_class_method :failure
      end
    end
  end
end
