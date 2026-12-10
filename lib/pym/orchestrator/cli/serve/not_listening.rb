# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/plain_failure")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class NotListening < SharedKernel::Generic::PlainFailure
        end
      end
    end
  end
end
