# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/call_expression"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  # The rule that a removal is made only where no other red rabbit is belongs to the walk,
  # and WalkTest checks it.
  class CallExpressionTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::CallExpression
    end

    def removed(source)
      edits(source).map { |edit| source.byteslice(edit.start_offset, edit.end_offset - edit.start_offset) }
    end

    def test_is_named_for_the_report
      assert_equal("CallExpression", construct_errors.name)
    end

    def test_removes_each_call_that_stands_as_a_statement_in_a_method
      source = "def save\n  validate\n  order.save\nend\n"

      assert_equal(["def save\n  nil\n  order.save\nend\n", "def save\n  validate\n  nil\nend\n"], changed(source))
    end

    def test_removes_a_call_with_arguments_and_a_block
      expected = ["nil\n", "notify(customer) { |sent| nil }\n"]

      assert_equal(expected, changed("notify(customer) { |sent| log(sent) }\n"))
    end

    def test_the_edit_covers_the_whole_call
      edit = edits("x = 1\nnotify(customer)\n").first

      assert_equal([6, 22, "nil"], [edit.start_offset, edit.end_offset, edit.replacement])
    end

    def test_removes_a_raise
      assert_equal(["def check\n  nil\nend\n"], changed("def check\n  raise ArgumentError\nend\n"))
    end

    def test_removes_a_call_in_each_kind_of_body
      sources = [
        "items.each { |item| item.save }\n",
        "if ready\n  start\nend\n",
        "case x\nwhen 1 then start\nelse stop\nend\n",
        "while running\n  tick\nend\n",
        "begin\n  run\nrescue\n  retry_later\nensure\n  close\nend\n",
        "-> { start }\n",
      ]

      assert_equal([2, 1, 2, 1, 3, 1], sources.map { |source| edits(source).size })
    end

    def test_removes_a_call_in_a_class_body_a_module_body_and_the_top_level
      source = [
        "configure",
        "class Order\n  attr_reader :total\nend",
        "module Billing\n  extend Helpers\nend",
        "class << self\n  attr_accessor :rate\nend",
      ].join("\n")

      assert_equal(["configure", "attr_reader :total", "extend Helpers", "attr_accessor :rate"], removed(source))
    end

    def test_removes_an_operator_call_that_stands_as_a_statement
      assert_equal(["items = []\nnil\n"], changed("items = []\nitems << item\n"))
    end

    def test_removes_a_call_that_stands_as_a_statement_in_parentheses
      assert_equal(["x = 1\n(nil)\n"], changed("x = 1\n(notify)\n"))
    end

    def test_removes_a_call_with_safe_navigation
      assert_equal(["x = 1\nnil\n"], changed("x = 1\norder&.save\n"))
    end

    def test_removes_a_call_whose_receiver_is_a_call
      assert_equal(["x = 1\nnil\n"], changed("x = 1\norder.items.clear\n"))
    end

    def test_removes_a_yield_that_stands_as_a_statement
      assert_equal(["def each\n  nil\n  @items\nend\n"], changed("def each\n  yield\n  @items\nend\n"))
    end

    def test_removes_a_yield_with_arguments
      assert_equal(["def each\n  nil\n  @items\nend\n"], changed("def each\n  yield 1, 2\n  @items\nend\n"))
    end

    def test_removes_a_yield_in_a_block
      assert_equal(["nil\n", "@items.each { |item| nil }\n"], changed("@items.each { |item| yield item }\n"))
    end

    def test_removes_a_bare_super_that_stands_as_a_statement
      source = "def initialize(name)\n  super\n  @name = name\nend\n"

      assert_equal(["def initialize(name)\n  nil\n  @name = name\nend\n"], changed(source))
    end

    def test_removes_a_bare_super_with_a_block
      assert_equal(["def each\n  nil\n  1\nend\n"], changed("def each\n  super { |item| item }\n  1\nend\n"))
    end

    def test_removes_the_last_statement_of_a_method_that_is_a_bare_super
      assert_equal(["def save\n  nil\nend\n"], changed("def save\n  super\nend\n"))
    end

    def test_removes_a_call_to_load_or_require_with_a_receiver
      assert_equal(["config.load(path)", "loader.require(name)"], removed("config.load(path)\nloader.require(name)\n"))
    end
  end
end
