# frozen_string_literal: true

require_relative "../protocol/json_value"
require_relative "poka_yoke_result"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class GreenRabbitTestResult < Data.define(
        :results,
        :buckets,
        :static_bucket,
        :files_loaded_in_poka_yokes,
        :duration_ms,
        :files_loaded_before_hook,
        :files_loaded,
        :hit_counts
      )
        include Protocol::JsonValue

        def self.byte_members
          %i[files_loaded_in_poka_yokes files_loaded_before_hook files_loaded]
        end

        def self.readers
          { results: method(:read_results).to_proc, hit_counts: method(:read_hit_counts).to_proc }
        end

        def self.read_results(values)
          values.map { |value| PokaYokeResult.from_h(value) }
        end

        def self.read_hit_counts(counts)
          # JSON keeps an object's keys as text.
          counts.to_h { |id, count| [Integer(id, 10), count] }
        end

        def initialize(files_loaded_before_hook: [], files_loaded: [], hit_counts: {}, **)
          super
        end

        def no_poka_yoke?
          results.empty?
        end

        # @dynamic results, buckets, static_bucket, files_loaded_in_poka_yokes, duration_ms, files_loaded_before_hook
        # @dynamic files_loaded, hit_counts
      end
    end
  end
end
