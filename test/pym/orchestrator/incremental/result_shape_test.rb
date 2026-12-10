# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/incremental/result_shape"

module PokaYokeMutation
  # Checks that a stored result's members are of the kinds that a red rabbit
  # test gives them, since the file that holds it is in the project's folder.
  class ResultShapeTest < Minitest::Test
    parallelize_me!

    include SampleValues

    OTHER_KINDS = {
      status_reason: 5,
      rejected_by: "Shop::DiscountTest#test_rate",
      controls: nil,
      poka_yokes_completed: 1.0,
      duration_ms: "41.5",
      static: nil,
    }.freeze
    private_constant(:OTHER_KINDS)

    def check(**changes)
      Orchestrator::Incremental::ResultShape.check(red_rabbit_result.with(**changes))
    end

    def test_a_result_that_a_run_gave_passes_as_it_is
      assert_equal([red_rabbit_result, red_rabbit_result.with(status_reason: nil)], [check, check(status_reason: nil)])
    end

    def test_a_member_of_another_kind_is_refused_by_name
      errors = OTHER_KINDS.map { |member, value| assert_raises(ArgumentError) { check(member => value) } }
      named = OTHER_KINDS.keys.map { |member| "the stored result of a red rabbit has #{member} of another kind" }

      assert_equal(named, errors.map(&:message))
    end

    def test_a_count_of_none_is_refused
      assert_raises(ArgumentError) { check(poka_yokes_completed: nil) }
    end

    def test_a_time_that_no_run_gives_is_refused_by_name
      times = [-1, -0.5, Float::INFINITY, -Float::INFINITY, 10 ** 400]
      errors = times.map { |time| assert_raises(ArgumentError) { check(duration_ms: time) } }
      messages = errors.map(&:message)

      assert_equal(["the stored result of a red rabbit has a duration_ms that can't happen"], messages.uniq)
    end

    def test_a_time_of_zero_or_of_a_whole_number_passes
      assert_equal([0, 0.0, 3], [0, 0.0, 3].map { |time| check(duration_ms: time).duration_ms })
    end
  end
end
