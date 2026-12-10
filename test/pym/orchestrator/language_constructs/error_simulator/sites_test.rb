# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/sites"

module PokaYokeMutation
  class SitesTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def children(source)
      node = Prism.parse(source).value.statements.body.first
      ErrorSimulator::Sites.children(node).map(&:slice)
    end

    def test_a_call_gives_all_its_children
      assert_equal(%w[a b], children("a.m(b)"))
    end

    def test_a_node_that_is_not_a_call_gives_all_its_children
      assert_equal(["1"], children("total = 1"))
    end

    def test_the_arguments_of_require_are_left_out
      assert_empty(children("require 'json'"))
    end

    def test_the_arguments_of_require_relative_are_left_out
      assert_empty(children("require_relative \"a\#{b}\""))
    end

    def test_the_arguments_of_load_are_left_out
      assert_empty(children("load(path + 'x')"))
    end

    def test_the_arguments_of_autoload_are_left_out
      assert_empty(children("autoload :Json, 'json'"))
    end

    def test_the_arguments_of_autoload_on_a_module_are_left_out_and_its_receiver_is_kept
      assert_equal(["Billing"], children("Billing.autoload(:Json, 'json')"))
    end

    def test_require_with_a_receiver_keeps_its_arguments
      assert_equal(["loader", "'json'"], children("loader.require('json')"))
    end

    def test_load_with_a_receiver_keeps_its_arguments
      assert_equal(["loader", "'json'"], children("loader.load('json')"))
    end

    def test_a_method_that_only_starts_like_a_loader_keeps_its_arguments
      assert_equal(["'json'"], children("require_all('json')"))
    end

    def test_a_loader_keeps_its_block
      assert_equal(["{ nil }"], children("require { nil }"))
    end

    def test_require_with_no_arguments_has_no_children
      assert_empty(children("require"))
    end

    def test_a_type_signature_has_no_children
      assert_empty(children("sig { params(rate: Float).returns(Float) }"))
    end

    def test_sig_with_a_receiver_keeps_its_children
      assert_equal(["T", "{ nil }"], children("T.sig { nil }"))
    end

    def test_sig_with_no_block_keeps_its_arguments
      assert_equal(["name"], children("sig(name)"))
    end

    def test_sig_with_a_block_argument_keeps_its_arguments
      assert_equal(["&block"], children("sig(&block)"))
    end

    def node(source)
      Prism.parse(source).value.statements.body.first
    end

    def test_a_call_that_loads_code_is_left_alone
      sources = ["require 'a'", "require_relative 'a'", "load 'a'", "autoload :A, 'a'", "Billing.autoload(:A, 'a')"]

      assert(sources.all? { |source| ErrorSimulator::Sites.left_alone?(node(source)) })
    end

    def test_a_node_that_is_neither_is_not_left_alone
      sources = ["loader.require 'a'", "'ls'", "ls", "`ls`", "sig { nil }", "1"]

      refute(sources.any? { |source| ErrorSimulator::Sites.left_alone?(node(source)) })
    end

    def test_a_condition_that_holds_the_script_guard_is_left_out
      sources = [
        "main if foo(__FILE__ == $0)",
        "main unless [__FILE__ == $0].any?",
        "main while items.any? { __FILE__ != $0 }",
        "foo { $0 == __FILE__ } ? a : b",
      ]

      assert_equal([["main"], ["main"], ["main"], ["a", ": b"]], sources.map { |source| children(source) })
    end

    def test_the_operands_of_a_logical_operator_and_a_negation_that_hold_the_script_guard_are_left_out
      sources = [
        "foo(__FILE__ == $0) && a",
        "a || foo(__FILE__ == $0)",
        "!foo(__FILE__ == $0)",
        "foo(__FILE__ == $0) and bar",
  ]

      assert_equal([["a"], ["a"], [], ["bar"]], sources.map { |source| children(source) })
    end

    def test_a_condition_that_holds_no_script_guard_is_kept
      assert_equal(["a(__FILE__ == name)", "main"], children("main if a(__FILE__ == name)"))
    end
  end
end
