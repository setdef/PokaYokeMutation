# frozen_string_literal: true

require_relative "../../shared_kernel/generic/plain_failure"
require_relative "../failures/bug_report"
require_relative "../failures/output_closed"
require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Failure
        def initialize(error)
          @error = error
        end

        def reply(id)
          fault.for(id).reply
        end

        private def fault
          error = @error
          case error
          when Fault then error
          when SignalException, SystemExit, Failures::OutputClosed then raise(error)
          when SharedKernel::Generic::PlainFailure then Fault.unfinished(error.message)
          else Fault.internal(Failures::BugReport.new(error).to_s)
          end
        end
      end
    end
  end
end
