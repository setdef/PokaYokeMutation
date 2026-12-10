# frozen_string_literal: true

require_relative("../test_helper")
require "prism"

# The literal files that a file's `require` and `require_relative` statements
# name, each as the statement's name and the literal that it passes. A
# statement whose argument isn't a literal string names no file that a reader
# of the source can follow.
#
# With `methods: false`, a statement inside a method body counts for nothing:
# it runs only when something calls the method, so it loads nothing when the
# file loads.
class RequireStatements < Prism::Visitor
  def self.named_in(tree, methods:)
    statements = new(methods:)
    tree.accept(statements)
    statements.named
  end

  attr_reader :named

  def initialize(methods:)
    super()
    @methods = methods
    @named = []
  end

  def visit_def_node(node)
    super if @methods
  end

  def visit_call_node(node)
    argument = node.arguments&.arguments&.first
    @named << [node.name, argument.unescaped] if load_statement?(node) && argument.is_a?(Prism::StringNode)
    super
  end

  private def load_statement?(node)
    %i[require require_relative].include?(node.name) && node.receiver.nil?
  end
end
