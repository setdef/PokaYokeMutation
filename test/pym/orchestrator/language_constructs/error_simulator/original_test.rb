# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "pym/orchestrator/language_constructs/error_simulator/original"

module PokaYokeMutation
  # Checks that the change an edit makes to a file is the same for two edits
  # exactly when they give the same file, without building either file.
  class OriginalTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def change(source, start_offset, end_offset, replacement)
      ErrorSimulator::Original.new(source).change(ErrorSimulator::Edit.new(start_offset, end_offset, replacement))
    end

    def test_gives_no_change_for_an_edit_that_puts_back_the_bytes_it_replaces
      assert_nil(change("x = 11\n", 4, 6, "11"))
    end

    def test_gives_no_change_for_an_edit_that_inserts_nothing
      assert_nil(change("x = 11\n", 4, 4, ""))
    end

    def test_gives_the_edit_that_keeps_the_most_of_the_start_of_the_file_and_then_of_its_end
      assert_equal(ErrorSimulator::Edit.new(5, 6, ""), change("x = 11\n", 4, 5, ""))
    end

    def test_gives_one_change_for_taking_out_either_of_two_equal_neighbors
      assert_equal(change("x = 11\n", 4, 5, ""), change("x = 11\n", 5, 6, ""))
    end

    def test_gives_one_change_for_inserting_anywhere_in_a_run_of_the_same_byte
      changes = [4, 5, 6].map { |offset| change("x = 11\n", offset, offset, "1") }

      assert_equal([ErrorSimulator::Edit.new(6, 6, "1")], changes.uniq)
    end

    def test_gives_one_change_for_a_replacement_that_puts_back_some_of_the_bytes_it_replaces
      assert_equal(change("x = 11\n", 5, 6, "9"), change("x = 11\n", 3, 6, " 19"))
    end

    def test_gives_one_change_for_an_insertion_that_repeats_what_follows_it
      assert_equal(ErrorSimulator::Edit.new(2, 2, "a"), change("aa", 0, 0, "a"))
    end

    def test_gives_one_change_for_a_deletion_that_ends_the_file_the_same_way
      assert_equal(change("aXa", 0, 2, ""), change("aXa", 1, 3, ""))
    end

    def test_gives_different_changes_for_edits_that_give_different_files
      refute_equal(change("x = 11\n", 4, 5, ""), change("x = 11\n", 4, 6, "9"))
    end

    def test_compares_the_bytes_of_a_multibyte_character
      assert_equal(change("é = éé\n", 5, 7, ""), change("é = éé\n", 7, 9, ""))
    end

    def test_gives_its_replacement_as_bytes
      assert_equal(Encoding::BINARY, change("é = 1\n", 5, 6, "é").replacement.encoding)
    end

    def test_gives_the_same_change_exactly_when_two_edits_give_the_same_file
      original = ErrorSimulator::Original.new("aab")
      edits = every_edit("aab", ["", "a", "b", "aa", "ab", "ba"])

      assert_equal(groups(edits) { |edit| built("aab", edit) }, groups(edits) { |edit| original.change(edit) })
    end

    private def every_edit(source, replacements)
      ranges = (0..(source.bytesize)).to_a.repeated_combination(2)
      ranges.flat_map { |from, to| replacements.map { |text| ErrorSimulator::Edit.new(from, to, text) } }
    end

    private def groups(edits, &)
      edits.group_by(&).values.to_set(&:to_set)
    end

    private def built(source, edit)
      "#{source.byteslice(0, edit.start_offset)}#{edit.replacement}#{source.byteslice((edit.end_offset)..)}"
    end
  end
end
