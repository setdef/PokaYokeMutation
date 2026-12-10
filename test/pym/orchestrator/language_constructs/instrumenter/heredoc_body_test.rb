# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/instrumenter/heredoc_body"

module PokaYokeMutation
  class HeredocBodyTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    parallelize_me!

    def test_the_body_of_a_string_that_is_not_a_heredoc_raises
      string = Prism.parse("?a\n").value.statements.body.first

      error = assert_raises(ArgumentError) { Instrumenter::HeredocBody.of(string, [string]) }

      assert_equal("Not a heredoc.", error.message)
    end
  end
end
