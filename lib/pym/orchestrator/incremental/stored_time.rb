# frozen_string_literal: true

require "time"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module StoredTime
        SHOWN = "%Y-%m-%d %H:%M:%S UTC"
        private_constant(:SHOWN)

        def self.read(text)
          Time.iso8601(text).utc.iso8601
        end

        def self.shown(text)
          Time.iso8601(text).utc.strftime(SHOWN)
        end
      end
    end
  end
end
