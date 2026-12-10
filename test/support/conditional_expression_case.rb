# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/conditional_expression"
require "pym/orchestrator/language_constructs/error_simulator/traversal"
require_relative("construct_errors_case")

module PokaYokeMutation
  # Helpers for the tests of the errors of the conditional expression: the errors,
  # and the nodes that a walk gives it, which leave out a condition or an
  # operand that holds the script guard.
  module ::ConditionalExpressionCase
    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::ConditionalExpression
    end

    def nodes_of(tree)
      traversal = Orchestrator::LanguageConstructs::ErrorSimulator::Traversal.new(tree)
      nodes = Enumerator.new { |yielder| traversal.each { |node, ancestors| yielder << [node, ancestors.dup] } }
      nodes.to_a
    end
  end
end
