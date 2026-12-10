# frozen_string_literal: true

require_relative "unloaded"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        class RaisedFailure < Data.define(:raised)
          include Unloaded

          # @dynamic raised
        end
      end
    end
  end
end
