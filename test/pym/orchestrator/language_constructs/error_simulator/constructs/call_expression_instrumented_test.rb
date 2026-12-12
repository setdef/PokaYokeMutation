# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/call_expression"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class CallExpressionInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::CallExpression
    end

    # Each program ends with a call to p, which is a statement and gets a
    # red rabbit of its own, counted in +count+.
    def assert_sites(count, source, holder: Prism::CallNode)
      assert_equal(count, assert_errors_site(source, construct_errors, holder:).size)
    end

    def test_a_call_in_a_method
      assert_sites(3, "def save(log)\n  log.push(:checked)\n  log.push(:saved)\n  log\nend\np save([])\n")
    end

    def test_a_call_in_a_block_under_a_modifier_if
      assert_sites(2, "seen = []\n[1, 2].each { |n| seen.push(n) if n > 1 }\np seen\n")
    end

    def test_a_call_with_arguments_written_without_parentheses
      assert_sites(2, "log = []\nlog.push :saved\np log\n")
    end

    def test_an_operator_call
      assert_sites(2, "log = []\nlog << :saved\np log\n")
    end

    def test_a_raise
      assert_sites(2, "def check\n  raise ArgumentError\nrescue ArgumentError\n  :raised\nend\np check\n")
    end

    def test_a_call_with_safe_navigation
      assert_sites(2, "log = []\nlog&.push(:saved)\np log\n")
    end

    def test_a_call_whose_argument_is_a_heredoc
      assert_sites(2, "log = []\nlog.push(<<~A)\n  saved\nA\np log\n")
    end

    def test_a_yield
      source = "def each\n  yield 1\n  yield 2\nend\nseen = []\neach { |n| seen.push(n) }\np seen\n"

      assert_sites(4, source, holder: [Prism::YieldNode, Prism::YieldNode, Prism::CallNode, Prism::CallNode])
    end

    def test_a_bare_super_in_initialize
      source = [
        "class A\n  def initialize\n    @a = 1\n  end\nend\n",
        "class B < A\n  def initialize\n    super\n    @b = 2\n  end\nend\n",
        "p B.new.instance_variables\n",
      ].join

      assert_sites(2, source, holder: [Prism::ForwardingSuperNode, Prism::CallNode])
    end

    def test_a_call_in_a_class_body
      assert_sites(2, "class Order\n  attr_accessor :total\nend\np Order.method_defined?(:total)\n")
    end
  end
end
