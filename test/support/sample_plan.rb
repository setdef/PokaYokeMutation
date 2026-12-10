# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/plan"
require "pym/shared_kernel/verification/green_rabbit_test_result"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # A green rabbit test of three poka-yokes to plan from, so that the tests of
  # the plan's statuses and of its time limits share it. test_rate took 100 ms
  # and reached red rabbits 3 and 6, test_later was skipped after it reached 4
  # and 6, and test_bulk took 20 ms and reached 3 and 5. Red rabbits 1 and 5
  # are static, and the green rabbit test took 200 ms, so its overhead is 50 ms.
  module ::SamplePlan
    PokaYoke = SharedKernel::Verification::PokaYoke
    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:PokaYoke, :RedRabbit)

    RATE = "Shop::DiscountTest#test_rate"
    BULK = "Shop::DiscountTest#test_bulk"
    LATER = "Shop::DiscountTest#test_later"
    public_constant(:RATE, :BULK, :LATER)

    private def plan_of(red_rabbits, green_rabbit_test = self.green_rabbit_test, config = self.config, paths = {})
      Orchestrator::Plan.new(green_rabbit_test, config).call(red_rabbits, paths)
    end

    private def config
      Orchestrator::Configure::Config.new(scope: [], test_runner: "minitest")
    end

    private def green_rabbit_test(**changes)
      SharedKernel::Verification::GreenRabbitTestResult.new(
        results: [result(RATE, 100.0), result(LATER, 30.0, "skipped"), result(BULK, 20.0)],
        buckets: { RATE => [3, 6], BULK => [3, 5], LATER => [4, 6] },
        static_bucket: [1, 5],
        files_loaded_in_poka_yokes: [],
        duration_ms: 200.0,
        **changes
      )
    end

    private def result(id, duration_ms, status = "passed")
      poka_yoke = PokaYoke.new(id:, name: id.split("#").last, file: "test/shop/discount_test.rb", location: nil)
      SharedKernel::Verification::PokaYokeResult.new(poka_yoke:, status:, failure_message: nil, duration_ms:)
    end

    private def red_rabbit(id, file = "lib/shop/discount.rb")
      RedRabbit.new(id:, file:, construct_name: "EqualityOperator", start_offset: 10, end_offset: 11, replacement: "!=")
    end
  end
end
