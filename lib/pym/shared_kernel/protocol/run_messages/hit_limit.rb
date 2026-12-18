# frozen_string_literal: true

require_relative "../json_value"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        class HitLimit < Data.define(:hits, :limit)
          include JsonValue

          # @dynamic hits, limit
        end
      end
    end
  end
end
