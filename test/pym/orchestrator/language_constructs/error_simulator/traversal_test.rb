# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/traversal"

module PokaYokeMutation
  class TraversalTest < Minitest::Test
    parallelize_me!

    def visits(source)
      traversal = Orchestrator::LanguageConstructs::ErrorSimulator::Traversal.new(Prism.parse(source).value)
      # The ancestors array changes as the traversal goes on, so each one is read
      # as it is yielded.
      nodes = Enumerator.new { |yielder| traversal.each { |node, ancestors| yielder.yield(node, ancestors) } }
      nodes.map { |node, ancestors| [node.class, ancestors.map(&:class)] }
    end

    def classes(source)
      visits(source).map(&:first)
    end

    def test_gives_each_node_before_the_nodes_inside_it
      expected = [
        Prism::ProgramNode,
        Prism::StatementsNode,
        Prism::LocalVariableWriteNode,
        Prism::ArrayNode,
        Prism::IntegerNode,
        Prism::IntegerNode,
      ]

      assert_equal(expected, classes("x = [1, 2]"))
    end

    def test_gives_the_root_no_ancestors
      assert_equal([Prism::ProgramNode, []], visits("1").first)
    end

    def test_gives_each_node_the_nodes_above_it_from_the_root_to_its_parent
      expected = [Prism::IntegerNode, [Prism::ProgramNode, Prism::StatementsNode, Prism::ArrayNode]]

      assert_equal(expected, visits("[1]").last)
    end

    def test_gives_the_ancestors_of_a_node_after_a_sibling_subtree_is_done
      assert_equal([Prism::IntegerNode, [Prism::ProgramNode, Prism::StatementsNode]], visits("[1]\n2").last)
    end

    def test_leaves_out_a_call_that_loads_code_and_its_arguments
      expected = [Prism::ProgramNode, Prism::StatementsNode, Prism::LocalVariableWriteNode, Prism::IntegerNode]

      assert_equal(expected, classes("require 'json'\nx = 1"))
    end

    def test_leaves_out_everything_inside_a_type_signature
      assert_equal([Prism::ProgramNode, Prism::StatementsNode, Prism::CallNode], classes("sig { 1 }"))
    end

    def test_leaves_out_a_call_that_loads_code_but_keeps_its_receiver_and_its_block
      expected = [
        Prism::ProgramNode,
        Prism::StatementsNode,
        Prism::CallNode,
        Prism::CallNode,
        Prism::BlockNode,
        Prism::StatementsNode,
        Prism::NilNode,
      ]

      assert_equal(expected, classes("a.b.autoload(:Json, 'json') { nil }"))
    end

    def test_leaves_out_a_call_that_loads_code_where_it_is_the_condition_of_an_if
      expected = [Prism::ProgramNode, Prism::StatementsNode, Prism::IfNode, Prism::StatementsNode, Prism::CallNode]

      assert_equal(expected, classes("if require('json')\n  a\nend"))
    end

    def test_gives_a_node_in_the_block_of_a_call_that_loads_code_that_call_as_an_ancestor
      expected = [
        Prism::NilNode,
        [Prism::ProgramNode, Prism::StatementsNode, Prism::CallNode, Prism::BlockNode, Prism::StatementsNode],
      ]

      assert_equal(expected, visits("require('json') { nil }").last)
    end

    def test_leaves_out_a_condition_that_holds_the_script_guard_and_everything_inside_it
      expected = [Prism::ProgramNode, Prism::StatementsNode, Prism::IfNode, Prism::StatementsNode, Prism::CallNode]

      assert_equal(expected, classes("if foo(a, __FILE__ == $0)\n  main\nend"))
    end

    def test_leaves_out_an_operand_that_holds_the_script_guard_and_keeps_the_other_operand
      expected = [Prism::ProgramNode, Prism::StatementsNode, Prism::AndNode, Prism::CallNode]

      assert_equal(expected, classes("foo(__FILE__ == $0) && main"))
    end
  end
end
