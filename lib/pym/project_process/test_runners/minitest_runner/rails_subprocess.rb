# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        module RailsSubprocess
          MODULE = "ActiveSupport::Testing::Isolation::Subprocess"
          NO_FORK = "The test class %<class>s includes ActiveSupport::Testing::Isolation, " \
            "so Rails runs its poka-yokes in a new Ruby process when Ruby has no fork or NO_FORK is set. " \
            "That process would load your unchanged code, so pym can't run a red rabbit through them. " \
            "Run pym where Ruby has fork, as on Linux and macOS, with NO_FORK unset, " \
            "or leave the class's file out of minitest.test-files."
          private_constant(:MODULE, :NO_FORK)

          def self.refuse(klass, name)
            # Rails includes Forking in ActiveSupport::Testing::Isolation where
            # Ruby has fork and NO_FORK isn't set, and Subprocess where it
            # isn't. It defines the module only once the project has loaded it.
            return unless ::Object.const_defined?(MODULE) && klass < ::Object.const_get(MODULE)

            raise(SharedKernel::Generic::UnsupportedError, format(NO_FORK, class: name))
          end
        end
      end
    end
  end
end
