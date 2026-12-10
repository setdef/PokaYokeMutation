# frozen_string_literal: true

require_relative("../test_helper")
require "prism"

# Reads from instrumented source which node a red rabbit's switch wraps, for
# SiteCase.
module SwitchedNodes
  def switched_node(instrumented, id)
    switch = nodes_in(Prism.parse(instrumented).value).find { |node| switch_of?(node, id) }
    hit_and_original = last_branch(switch).statements.body.first
    in_parentheses(hit_and_original.body.body.last)
  end

  def switch_of?(node, id)
    node.is_a?(Prism::IfNode) && node.predicate.slice == "::PokaYokeMutation::Active.id == #{id}"
  end

  def last_branch(switch)
    tail = switch.compact_child_nodes.last
    tail.is_a?(Prism::IfNode) ? last_branch(tail) : tail
  end

  def in_parentheses(parentheses)
    statements = parentheses.body
    statements.body.one? ? statements.body.first : statements
  end
end
