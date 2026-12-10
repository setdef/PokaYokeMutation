# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/optional_chaining"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class OptionalChainingSkipsTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::OptionalChaining
    end

    def test_makes_no_red_rabbit_of_a_call_with_a_dot
      assert_empty(edits("order.total\norder.total = 0\norder.total += 1\norder.total ||= 0\n"))
    end

    def test_makes_no_red_rabbit_of_a_call_with_a_scope_operator_or_no_operator
      assert_empty(edits("Order::total\ntotal\nf(1)\na + b\na[0]\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_self
      assert_empty(edits("self&.total\nself&.total = 1\nself&.total += 1\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_a_number
      assert_empty(edits("1&.succ\n1.5&.floor\n2r&.numerator\n3i&.imaginary\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_a_string
      assert_empty(edits("'a'&.size\n\"a\#{b}\"&.size\n?a&.size\n`ls`&.size\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_a_symbol_or_a_regexp
      assert_empty(edits(":a&.size\n:\"a\#{b}\"&.size\n/a/&.source\n/a\#{b}/&.source\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_an_array_or_a_hash
      assert_empty(edits("[1]&.size\n%w[a]&.size\n{ a: 1 }&.size\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_true_or_false
      assert_empty(edits("true&.to_s\nfalse&.to_s\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_a_lambda
      assert_empty(edits("->(x) { x }&.call(1)\n"))
    end

    def test_makes_no_red_rabbit_when_the_receiver_is_a_source_constant
      assert_empty(edits("__FILE__&.size\n__LINE__&.succ\n__ENCODING__&.name\n"))
    end

    def test_makes_a_red_rabbit_of_a_chain_after_a_literal_receiver
      assert_equal(["1&.succ.succ"], changed("1&.succ&.succ"))
    end

    def test_makes_a_red_rabbit_of_the_safe_navigation_inside_a_literal_array
      assert_equal(["[a.b]"], changed("[a&.b]"))
    end
  end
end
