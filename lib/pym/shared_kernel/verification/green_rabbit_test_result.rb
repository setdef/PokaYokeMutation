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
        :files_loaded
      )
        include Protocol::JsonValue

        def self.byte_members
          %i[files_loaded_in_poka_yokes files_loaded_before_hook files_loaded]
        end

        def self.readers
          { results: method(:read_results).to_proc }
        end

        def self.read_results(values)
          values.map { |value| PokaYokeResult.from_h(value) }
        end

        def initialize(files_loaded_before_hook: [], files_loaded: [], **)
          super
        end

        def no_poka_yoke?
          results.empty?
        end

        # @dynamic results, buckets, static_bucket, files_loaded_in_poka_yokes, duration_ms, files_loaded_before_hook
        # @dynamic files_loaded
      end
    end
  end
end
