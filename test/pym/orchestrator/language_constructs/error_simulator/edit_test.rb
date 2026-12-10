# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/edit"

module PokaYokeMutation
  # Checks that an edit holds its byte range and replacement, compares by value,
  # and can be made over a span.
  class EditTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def test_holds_its_members
      edit = ErrorSimulator::Edit.new(start_offset: 10, end_offset: 11, replacement: "-")

      assert_equal({ start_offset: 10, end_offset: 11, replacement: "-", description: nil }, edit.to_h)
    end

    def test_holds_a_description_when_given_one
      edit = ErrorSimulator::Edit.new(10, 11, "-", "Anchor \"^\" was removed at offset 0.")

      assert_equal("Anchor \"^\" was removed at offset 0.", edit.description)
    end

    def test_has_no_description_unless_given_one
      assert_nil(ErrorSimulator::Edit.new(10, 11, "-").description)
    end

    def test_edits_with_different_descriptions_differ
      refute_equal(ErrorSimulator::Edit.new(10, 11, "-", "a"), ErrorSimulator::Edit.new(10, 11, "-", "b"))
    end

    def test_is_made_over_a_span_with_a_description
      edit = ErrorSimulator::Edit.over(ErrorSimulator::Edit.new(10, 11, "-"), "*", "swapped")

      assert_equal(ErrorSimulator::Edit.new(10, 11, "*", "swapped"), edit)
    end

    def test_edits_with_equal_members_are_equal
      assert_equal(
        ErrorSimulator::Edit.new(start_offset: 10, end_offset: 11, replacement: "-"),
        ErrorSimulator::Edit.new(10, 11, "-")
      )
    end

    def test_edits_with_different_replacements_differ
      refute_equal(ErrorSimulator::Edit.new(10, 11, "-"), ErrorSimulator::Edit.new(10, 11, "*"))
    end

    def test_is_made_over_the_range_of_a_prism_location
      node = Prism.parse("total = a + b\n").value.statements.body.first.value

      assert_equal(ErrorSimulator::Edit.new(8, 13, "a - b"), ErrorSimulator::Edit.over(node.location, "a - b"))
    end

    def test_is_made_over_the_range_of_another_edit
      assert_equal(
        ErrorSimulator::Edit.new(10, 11, "*"),
        ErrorSimulator::Edit.over(ErrorSimulator::Edit.new(10, 11, "-"), "*")
      )
    end
  end
end
