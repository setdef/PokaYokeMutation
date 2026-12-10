# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/stored_runs")
require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/incremental/stored_text"

module PokaYokeMutation
  # Checks how a stored run reads from the text of its file, which comes from
  # the project's folder.
  class StoredTextTest < Minitest::Test
    parallelize_me!

    include SampleValues
    include StoredRuns

    def parse(text)
      Orchestrator::Incremental::StoredText.parse(text)
    end

    # The text of the stored run with its member `name` holding `value`.
    def with_member(name, value)
      JSON.generate(stored.as_json.merge({ name => value }.transform_keys(&:to_s)))
    end

    def test_a_stored_run_survives_a_round_trip_through_its_text
      assert_equal([stored], parse(stored.to_json))
    end

    def test_a_run_stored_by_another_version_is_refused_as_such
      text = with_member(:pym, "0.0.1")

      assert_equal("another version of pym stored them", refusal { parse(text) })
    end

    def test_a_run_stored_without_its_version_member_is_refused_as_another_version
      without_version = JSON.parse(stored.to_json).except("pym").to_json

      assert_equal("another version of pym stored them", refusal { parse(without_version) })
    end

    def test_a_version_that_is_not_this_one_is_refused_whatever_it_is_like
      versions = ["", PokaYokeMutation::VERSION[0..-2], "#{PokaYokeMutation::VERSION}.1", nil, 4]
      reasons = versions.map { |version| refusal { parse(with_member(:pym, version)) } }

      assert_equal(["another version of pym stored them"], reasons.uniq)
    end

    def test_whatever_standard_error_the_reading_raises_is_refused_with_its_class_and_its_first_line
      reason = refusal { Orchestrator::Incremental::StoredText.reading { raise(KeyError, "no key\nsecond line") } }

      assert_match(/\(KeyError: no key\)\z/, reason)
    end

    def test_the_message_of_the_error_is_cut_to_a_hundred_characters
      reason = refusal { Orchestrator::Incremental::StoredText.reading { raise(KeyError, "k" * 500) } }

      assert_match(/\(KeyError: k{100}\)\z/, reason)
    end

    def test_text_that_is_no_stored_run_is_refused_with_the_class_of_what_its_reading_raised
      parsed, listed, results = ["not json", "[]", with_member(:results, "none")].map { |text| refusal { parse(text) } }

      assert_match(/\Apym can't read stored results from the file \(JSON::ParserError: /, parsed)
      assert_match(/\(TypeError: /, listed)
      assert_match(/\(NoMethodError: /, results)
    end

    def test_text_that_is_not_valid_utf_8_is_refused_with_a_reason_that_is
      reason = refusal { parse("caf\xE9") }

      assert_equal([true, true], [reason.valid_encoding?, reason.include?("JSON::ParserError: ")])
    end

    def test_a_result_with_a_time_that_json_reads_as_infinity_is_refused
      text = stored.to_json.sub("\"duration_ms\":41.5", "\"duration_ms\":1e999")

      reason = refusal { parse(text) }

      assert_match(/\(ArgumentError: the stored result of a red rabbit has a duration_ms that can't happen\)/, reason)
    end

    def test_stored_runs_of_other_options_that_are_not_a_list_of_stored_runs_are_refused
      reasons = [{}, ["run"]].map { |others| refusal { parse(with_member(:others, others)) } }

      assert_equal(
        [true, true],
        reasons.map do |reason|
          reason.include?(%("others", the stored verifications of other options, isn't an array of objects))
        end,
        reasons
      )
    end

    def test_the_stored_runs_of_other_options_follow_the_last_run
      other = stored(results: [])

      assert_equal([stored, other], parse(with_member(:others, [other.as_json])))
    end

    def test_a_time_that_is_not_one_is_refused
      assert_match(/\(ArgumentError: /, refusal { parse(with_member(:stored_at, "soon")) })
    end
  end
end
