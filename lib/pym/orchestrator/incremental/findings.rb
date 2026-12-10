# frozen_string_literal: true

require_relative "fingerprint"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Findings
        def initialize(green_rabbit_test)
          @green_rabbit_test = green_rabbit_test
        end

        def fingerprint
          Fingerprint.of(maps.map { |part| part.sort.inspect })
        end

        private def maps
          [
            @green_rabbit_test.static_bucket,
            @green_rabbit_test.files_loaded_in_poka_yokes,
            @green_rabbit_test.files_loaded_before_hook,
          ]
        end
      end
    end
  end
end
