# frozen_string_literal: true

require_relative "../../../wording/two_decimals"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class FileTree
          class Row < Data.define(:name, :depth, :file, :metrics)
            def count(status)
              metrics.of(status)
            end

            def miss_rate(kind)
              metrics.public_send(kind)
            end

            def rate_text(kind)
              value = miss_rate(kind)&.percent
              value ? Wording::TwoDecimals.of(value) : "n/a"
            end

            # @dynamic name, depth, file, metrics
          end
        end
      end
    end
  end
end
