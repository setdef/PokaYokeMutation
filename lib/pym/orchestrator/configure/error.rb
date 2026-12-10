# frozen_string_literal: true

require_relative("../../shared_kernel/generic/plain_failure")

module PokaYokeMutation
  module Orchestrator
    class Configure
      class Error < SharedKernel::Generic::PlainFailure
      end
    end
  end
end
