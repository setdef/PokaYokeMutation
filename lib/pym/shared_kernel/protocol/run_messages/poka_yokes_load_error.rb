# frozen_string_literal: true

require_relative("../../generic/plain_failure")

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        class PokaYokesLoadError < SharedKernel::Generic::PlainFailure
          FAILED = "The project's poka-yokes failed to load, so pym can't run red rabbits through them. " \
            "Loading them raised:\n%<raised>s"
          UNBUNDLED = "pym can't set up the project's bundle, so it can't load the poka-yokes or run red rabbits " \
            "through them. Setting it up raised:\n%<raised>s"
          ERRORS = "\nThe end of the process's standard error:\n%<errors>s"
          ADVICE = "\nRun `bundle install` to install the gems that the Gemfile lists, or correct the Gemfile " \
            "if Bundler can't read it, then run `pym verify` again."
          private_constant(:ADVICE, :ERRORS, :FAILED, :UNBUNDLED)

          def self.raised(raised, errors)
            new(with_errors(format(FAILED, raised:), errors).chomp)
          end

          def self.unbundled(raised, errors)
            # The advice ends the message, where the eye lands.
            new(with_errors(format(UNBUNDLED, raised:), errors).chomp + ADVICE)
          end

          def self.with_errors(text, errors)
            errors.empty? ? text : text + format(ERRORS, errors:)
          end
          private_class_method(:with_errors)
        end
      end
    end
  end
end
