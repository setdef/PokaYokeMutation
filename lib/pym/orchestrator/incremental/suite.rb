# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/json_value"
require_relative "fingerprint"
require_relative "poka_yoke_changes"
require_relative "suite_shape"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Suite < Data.define(:files, :poka_yokes)
        include SharedKernel::Protocol::JsonValue

        def self.of(test_files, green_rabbit_test)
          buckets = green_rabbit_test.buckets
          rests_on = test_files.rests_on
          new(
            files: test_files.digests.to_h { |path, digest| [key(path), digest] },
            poka_yokes: green_rabbit_test.results.map { |result| entry(result, buckets, rests_on) }
          )
        end

        def self.key(text)
          Fingerprint.of([text].compact)
        end

        def self.entry(result, buckets, rests_on)
          id = result.poka_yoke.id
          # A poka-yoke's time and failure message differ from verification to verification with
          # nothing changed.
          found = [result.with(failure_message: nil, duration_ms: nil).inspect, buckets.fetch(id, []).sort.inspect]
          [key(id), Fingerprint.of(found), *rests_on.fetch(id, []).map { |file| key(file) }]
        end

        def self.readers
          { files: SuiteShape.method(:files).to_proc, poka_yokes: SuiteShape.method(:poka_yokes).to_proc }
        end

        def changes_since(earlier)
          PokaYokeChanges.new(self, earlier)
        end

        # @dynamic files, poka_yokes
      end
    end
  end
end
