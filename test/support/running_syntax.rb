# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  # The syntax of the Ruby that runs the suite, which the instrumenter's tests
  # parse with when the Ruby's version isn't what they check.
  module ::RunningSyntax
    SYNTAX = SharedKernel::LanguageConstructs::Syntax.new(ruby_version: RUBY_VERSION)
    public_constant(:SYNTAX)
  end
end
