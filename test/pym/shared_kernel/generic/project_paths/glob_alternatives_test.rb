# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/project_paths/glob_alternatives"

module PokaYokeMutation
  # Checks the patterns that a glob stands for, which Dir.glob reads from its
  # braces and gives no method for.
  class GlobAlternativesTest < Minitest::Test
    parallelize_me!

    def alternatives(pattern)
      SharedKernel::Generic::ProjectPaths::GlobAlternatives.new(pattern).to_a
    end

    def test_a_pattern_with_no_group_stands_for_itself
      assert_equal(["lib/*.rb"], alternatives("lib/*.rb"))
    end

    def test_each_alternative_of_a_group_makes_a_pattern_in_order
      assert_equal(["lib/a.rb", "app/a.rb"], alternatives("{lib,app}/a.rb"))
    end

    def test_a_group_inside_a_group_is_replaced_before_the_group_around_it
      assert_equal(%w[a b d c], alternatives("{a,{b,c},d}"))
    end

    def test_two_groups_make_every_combination
      assert_equal(%w[a1 a2 b1 b2], alternatives("{a,b}{1,2}"))
    end

    def test_an_empty_alternative_stands_for_nothing
      assert_equal(%w[lib lib/a], alternatives("lib{,/a}"))
    end

    def test_an_empty_group_is_one_empty_alternative
      assert_equal(%w[ab], alternatives("a{}b"))
    end

    def test_a_group_of_one_alternative_stands_for_it
      assert_equal(["a"], alternatives("{a}"))
    end

    def test_a_backslash_makes_a_brace_ordinary
      assert_equal(["\\{a,b}"], alternatives("\\{a,b}"))
    end

    def test_a_backslash_before_a_comma_keeps_the_alternatives_together
      assert_equal(["a\\,b"], alternatives("{a\\,b}"))
    end

    def test_an_escaped_backslash_leaves_the_brace_after_it_a_brace
      assert_equal(["\\\\x", "\\\\y"], alternatives("\\\\{x,y}"))
    end

    def test_a_brace_with_no_brace_to_close_it_is_an_ordinary_character
      assert_equal(["{a,b", "a}"], alternatives("{a,b") + alternatives("a}"))
    end

    def test_a_pattern_of_bytes_that_are_not_utf8_gives_bytes
      assert_equal(["caf\xE9".b, "x".b], alternatives("{caf\xE9,x}"))
    end
  end
end
