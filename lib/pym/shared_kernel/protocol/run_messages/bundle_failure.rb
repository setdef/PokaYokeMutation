# frozen_string_literal: true

require_relative "poka_yokes_load_error"
require_relative "raised_failure"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        class BundleFailure < RaisedFailure
          def error(errors)
            PokaYokesLoadError.unbundled(raised, errors)
          end
        end
      end
    end
  end
end
