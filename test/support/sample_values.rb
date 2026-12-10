# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/red_rabbit_result"
require "pym/shared_kernel/verification/green_rabbit_test_result"
require "pym/shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  # Builds one of each value that passes between the stages, so that the tests
  # of a value and of the values that hold it share their samples.
  module ::SampleValues
    Location = SharedKernel::Verification::Location
    Position = SharedKernel::Verification::Position
    PokaYoke = SharedKernel::Verification::PokaYoke
    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    private_constant(:Location, :Position, :PokaYoke, :PokaYokeResult)

    def position
      Position.new(line: 8, column: 3)
    end

    def location
      Location.new(start: position, end: Position.new(line: 12, column: 6))
    end

    def sample_poka_yoke
      PokaYoke.new(id: "Shop::DiscountTest#test_rate", name: "test_rate", file: "test/shop/discount_test.rb", location:)
    end

    def sample_result(status: "failed", failure_message: "Expected 90, got 100")
      PokaYokeResult.new(poka_yoke: sample_poka_yoke, status:, failure_message:, duration_ms: 0.25)
    end

    def green_rabbit_test_result
      SharedKernel::Verification::GreenRabbitTestResult.new(
        results: [sample_result, sample_result(status: "passed", failure_message: nil)],
        buckets: { "Shop::DiscountTest#test_rate": [3, 4] }.transform_keys(&:to_s),
        static_bucket: [1],
        files_loaded_in_poka_yokes: ["lib/shop/tax.rb"],
        duration_ms: 1.75
      )
    end

    def red_rabbit
      SharedKernel::Verification::RedRabbit.new(
        id: 7,
        file: "lib/shop/discount.rb",
        construct_name: "EqualityOperator",
        start_offset: 10,
        end_offset: 11,
        replacement: "-"
      )
    end

    def red_rabbit_test
      SharedKernel::Verification::RedRabbitTest.new(
        red_rabbit:,
        static: false,
        poka_yoke_ids: ["Shop::DiscountTest#test_rate"],
        controls: ["Shop::DiscountTest#test_rate"],
        timeout_ms: 1500
      )
    end

    def red_rabbit_result(status: "Rejected")
      Orchestrator::RedRabbitResult.new(
        red_rabbit:,
        status:,
        status_reason: "Expected 90, got 100",
        rejected_by: ["Shop::DiscountTest#test_rate"],
        controls: ["Shop::DiscountTest#test_rate"],
        poka_yokes_completed: 1,
        duration_ms: 41.5,
        static: false
      )
    end
  end
end
