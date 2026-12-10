# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"
require "pym/project_process/runtime/green_rabbit_test_observer"
require_relative("../../../support/testing/observer")

module PokaYokeMutation
  # Checks that the green rabbit test's observer gives each poka-yoke its own
  # bucket in the recorder, passes each start and result on as it happens, and
  # builds the green rabbit test's result: each poka-yoke's result and bucket,
  # the static bucket, the files first loaded in a poka-yoke, and the time from
  # the first poka-yoke's start to the last one's end.
  class GreenRabbitTestObserverTest < Minitest::Test
    PokaYoke = SharedKernel::Verification::PokaYoke
    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    private_constant(:PokaYoke, :PokaYokeResult)

    parallelize_me!

    RATE = PokaYoke.new(id: "Shop::DiscountTest#test_rate", name: "test_rate", file: nil, location: nil)
    BULK = PokaYoke.new(id: "Shop::DiscountTest#test_bulk", name: "test_bulk", file: nil, location: nil)
    private_constant(:RATE, :BULK)

    def recorder
      @recorder ||= ProjectProcess::Runtime::Recorder.new
    end

    def forwarded
      @forwarded ||= Testing::Observer.new
    end

    def observer
      times = [10.0, 12.5, 20.25]
      span = ProjectProcess::Runtime::PokaYokeSpan.new(-> { times.shift })
      @observer ||= ProjectProcess::Runtime::GreenRabbitTestObserver.new(forwarded, recorder, span)
    end

    def passed(poka_yoke)
      PokaYokeResult.new(poka_yoke:, status: "passed", failure_message: nil, duration_ms: 1.0)
    end

    def during(poka_yoke)
      observer.poka_yoke_started(poka_yoke)
      yield
      observer.poka_yoke_finished(passed(poka_yoke))
    end

    # Records hit 1 before the poka-yokes, 3 in test_rate, and 2 between them.
    # test_bulk reaches no red rabbit, and first loads lib/shop/tax.rb.
    def run_two_tests
      recorder.record([1])
      during(RATE) { recorder.record([3]) }
      recorder.record([2])
      during(BULK) { recorder.load_began("lib/shop/tax.rb") }
      observer.result
    end

    def test_the_result_holds_each_poka_yokes_result_in_the_order_they_ran
      assert_equal([passed(RATE), passed(BULK)], run_two_tests.results)
    end

    def test_the_result_holds_each_poka_yokes_bucket_by_its_id
      assert_equal({ RATE.id => [3], BULK.id => [] }, run_two_tests.buckets)
    end

    def test_the_result_holds_the_hits_outside_any_poka_yoke_as_the_static_bucket
      assert_equal([1, 2], run_two_tests.static_bucket.sort)
    end

    def test_the_result_holds_the_files_first_loaded_in_a_poka_yoke
      assert_equal(["lib/shop/tax.rb"], run_two_tests.files_loaded_in_poka_yokes)
    end

    def test_the_result_times_the_poka_yokes_from_the_first_start_to_the_last_end
      assert_in_delta(10.25, run_two_tests.duration_ms)
    end

    def test_each_start_and_result_is_passed_on
      run_two_tests

      assert_equal(%i[started finished started finished], forwarded.events.map(&:first))
    end

    def test_a_green_rabbit_test_of_no_poka_yokes_took_no_time
      assert_in_delta(0.0, observer.result.duration_ms)
    end
  end
end
