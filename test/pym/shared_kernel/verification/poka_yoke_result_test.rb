# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks that a test result holds its members, compares by value, refuses a
  # status it doesn't know, and survives a round trip through JSON.
  class PokaYokeResultTest < Minitest::Test
    parallelize_me!

    include SampleValues

    def test_holds_its_members
      assert_equal(
        { poka_yoke: sample_poka_yoke, status: "failed", failure_message: "Expected 90, got 100", duration_ms: 0.25 },
        sample_result.to_h
      )
    end

    def test_results_with_equal_members_are_equal
      assert_equal(sample_result, SharedKernel::Verification::PokaYokeResult.new(*sample_result.to_h.values))
    end

    def test_results_with_different_statuses_differ
      refute_equal(sample_result, sample_result(status: "skipped"))
    end

    def test_each_status_is_accepted
      statuses = SharedKernel::Verification::PokaYokeResult::STATUSES.map { |status| sample_result(status:).status }

      assert_equal(SharedKernel::Verification::PokaYokeResult::STATUSES, statuses)
    end

    def test_the_statuses_are_passed_failed_and_skipped
      assert_equal(%w[passed failed skipped], SharedKernel::Verification::PokaYokeResult::STATUSES)
    end

    def test_a_status_it_does_not_know_is_refused
      error = assert_raises(ArgumentError) { sample_result(status: "failure") }

      assert_equal('unknown poka-yoke status "failure", expected one of passed, failed, skipped', error.message)
    end

    def test_a_status_that_is_not_a_string_is_refused
      assert_raises(ArgumentError) { sample_result(status: :failed) }
    end

    def test_a_status_it_does_not_know_is_refused_when_read_from_json
      text = sample_result.to_json.sub("failed", "failure")

      assert_raises(ArgumentError) { SharedKernel::Verification::PokaYokeResult.from_json(text) }
    end

    def test_a_round_trip_through_json_gives_an_equal_result
      assert_equal(sample_result, SharedKernel::Verification::PokaYokeResult.from_json(sample_result.to_json))
    end

    def test_a_result_with_no_message_survives_a_round_trip
      result = sample_result(status: "passed", failure_message: nil)

      assert_equal(result, SharedKernel::Verification::PokaYokeResult.from_json(result.to_json))
    end

    def test_a_message_that_is_not_valid_utf_8_is_written_with_replacement_characters
      result = sample_result(failure_message: "bad \xFF byte")

      assert_equal("bad \u{FFFD} byte", SharedKernel::Verification::PokaYokeResult.from_json(result.to_json).failure_message)
    end

    def test_a_binary_message_is_written_with_replacement_characters
      result = sample_result(failure_message: "caf\xC3\xA9 \xFF".b)

      assert_equal("caf\u{FFFD}\u{FFFD} \u{FFFD}", SharedKernel::Verification::PokaYokeResult.from_json(result.to_json).failure_message)
    end

    def test_a_message_in_another_encoding_is_written_in_utf8
      result = sample_result(failure_message: "caf\xE9".dup.force_encoding(Encoding::ISO_8859_1))

      assert_equal("café", SharedKernel::Verification::PokaYokeResult.from_json(result.to_json).failure_message)
    end
  end
end
