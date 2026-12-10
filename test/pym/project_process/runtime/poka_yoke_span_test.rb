# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"
require "pym/project_process/runtime/poka_yoke_span"

module PokaYokeMutation
  # Checks that a test span times the first start to the last finish on the
  # monotonic clock.
  #
  # This class runs serially because its tests replace
  # `PokaYokeMutation::SharedKernel::Generic::Processes::MonotonicClock.milliseconds`, which every thread shares.
  class PokaYokeSpanTest < Minitest::Test
    def test_the_span_counts_from_the_first_start_to_the_last_finish
      times = [1.0, 5.0, 9.0, 12.0]
      span = ProjectProcess::Runtime::PokaYokeSpan.new(-> { times.shift })
      span.started
      span.finished
      span.started
      span.finished

      assert_in_delta(8.0, span.duration_ms)
    end

    def test_a_span_with_a_start_and_no_finish_is_empty
      span = ProjectProcess::Runtime::PokaYokeSpan.new(-> { 4.0 })
      span.started

      assert_in_delta(0.0, span.duration_ms)
    end

    def test_the_default_clock_is_the_monotonic_clock
      times = [2.0, 7.5]
      SharedKernel::Generic::Processes::MonotonicClock.stub(:milliseconds, -> { times.shift }) do
        span = ProjectProcess::Runtime::PokaYokeSpan.new
        span.started
        span.finished

        assert_in_delta(5.5, span.duration_ms)
      end
    end
  end
end
