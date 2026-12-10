# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/wording/sentence_list"

module PokaYokeMutation
  # Checks the list that a sentence makes of its items.
  class SentenceListTest < Minitest::Test
    parallelize_me!

    def test_a_list_has_the_commas_and_the_and_of_a_sentence
      assert_equal(
        ["", "a", "a and b", "a, b, and c", "a, b, c, and d"],
        [[], ["a"], %w[a b], %w[a b c], %w[a b c d]].map { |items| Orchestrator::Wording::SentenceList.new(items).to_s }
      )
    end

    def test_a_list_has_the_conjunction_that_it_is_given
      assert_equal(
        ["a or b", "a, b, or c"],
        [%w[a b], %w[a b c]].map { |items| Orchestrator::Wording::SentenceList.new(items, "or").to_s }
      )
    end
  end
end
