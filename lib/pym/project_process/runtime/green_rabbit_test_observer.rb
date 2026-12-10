# frozen_string_literal: true

require_relative "../../shared_kernel/verification/green_rabbit_test_result"
require_relative "poka_yoke_span"
require_relative "recorder"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class GreenRabbitTestObserver
        def self.buckets(results, poka_yokes)
          results.to_h do |result|
            poka_yoke = result.poka_yoke
            [poka_yoke.id, poka_yokes.fetch(poka_yoke, Set.new).to_a]
          end
        end

        def initialize(observer, recorder = RECORDER, span = PokaYokeSpan.new)
          @observer = observer
          @recorder = recorder
          @span = span
          @results = []
        end

        def poka_yoke_started(poka_yoke)
          @span.started
          @observer.poka_yoke_started(poka_yoke)
          @recorder.poka_yoke_started(poka_yoke)
        end

        def poka_yoke_finished(result)
          # The bucket closes before the result goes out, so that the hits of
          # what the observer does stay out of the poka-yoke's bucket.
          @recorder.poka_yoke_finished(result)
          @span.finished
          @results << result
          @observer.poka_yoke_finished(result)
        end

        def result
          recorder = @recorder
          results = @results.dup
          SharedKernel::Verification::GreenRabbitTestResult.new(
            results:,
            buckets: GreenRabbitTestObserver.buckets(results, recorder.poka_yokes),
            static_bucket: recorder.static.to_a,
            files_loaded_in_poka_yokes: recorder.loaded.to_a,
            duration_ms: @span.duration_ms
          )
        end
      end
    end
  end
end
