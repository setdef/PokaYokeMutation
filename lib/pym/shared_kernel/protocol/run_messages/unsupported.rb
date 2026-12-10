# frozen_string_literal: true

require_relative "../../generic/unsupported_error"
require_relative "unloaded"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        class Unsupported < Data.define(:reason)
          include Unloaded

          def error(_errors)
            Generic::UnsupportedError.new(reason)
          end

          # @dynamic reason
        end
      end
    end
  end
end
