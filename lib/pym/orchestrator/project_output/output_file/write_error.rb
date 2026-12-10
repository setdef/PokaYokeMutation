# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/plain_failure")

module PokaYokeMutation
  module Orchestrator
    module ProjectOutput
      class OutputFile
        class WriteError < SharedKernel::Generic::PlainFailure
        end
      end
    end
  end
end
