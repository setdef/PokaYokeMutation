# frozen_string_literal: true

require_relative("plain_failure")

module PokaYokeMutation
  module SharedKernel
    module Generic
      class UnsupportedError < SharedKernel::Generic::PlainFailure
      end
    end
  end
end
