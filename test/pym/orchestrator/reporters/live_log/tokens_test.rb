# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/live_log/tokens"

module PokaYokeMutation
  # Checks the secrets that the run makes for its reports.
  class LiveLogTokensTest < Minitest::Test
    parallelize_me!

    Tokens = Orchestrator::Reporters::LiveLog::Tokens
    private_constant(:Tokens)

    def test_a_random_token_has_43_characters_that_a_url_holds_as_they_are
      assert_match(/\A[\w-]{43}\z/, Tokens.random.to_s)
    end

    def test_two_random_tokens_differ
      refute_equal(Tokens.random.to_s, Tokens.random.to_s)
    end
  end
end
