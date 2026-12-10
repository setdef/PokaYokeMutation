# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/error"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      module ParentRaised
        RAISED = "The fork parent raised %<error>s.\n%<errors>s"
        BACKTRACE = "backtrace"
        private_constant(:RAISED, :BACKTRACE)

        def self.check(said, folder)
          # The parent's own error, which it writes as it ends, is the only line without a relay
          # key.
          return said unless (said.keys - [BACKTRACE]) == ["error"]

          raise(raised(said, folder))
        end

        def self.raised(said, folder)
          error = SharedKernel::Protocol::RunMessages::Error.new(
            format(RAISED, error: said["error"], errors: folder.tail).chomp
          )
          backtrace = said[BACKTRACE]
          lines = Array(backtrace).grep(String)
          # The parent's backtrace, so that the report of this error shows where the parent raised,
          # which the orchestrator's frames never show.
          error.set_backtrace(_ = lines) if !lines.empty? && lines == backtrace
          error
        end
        private_class_method(:raised)
      end
    end
  end
end
