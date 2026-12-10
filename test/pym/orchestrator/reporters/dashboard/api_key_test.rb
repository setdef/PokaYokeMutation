# frozen_string_literal: true

require_relative("../../../../test_helper")
require "net/http"
require "pym/orchestrator/reporters/dashboard/api_key"

module PokaYokeMutation
  # Checks that the key is read from the environment and left there, goes only
  # into the header of a request, and shows a label wherever something prints it.
  class DashboardApiKeyTest < Minitest::Test
    parallelize_me!

    KEY = "0b0d9f0c-secret"
    VARIABLE = "STRYKER_DASHBOARD_API_KEY"
    private_constant(:KEY, :VARIABLE)

    def test_reads_the_key_and_changes_nothing_in_the_environment
      env = { VARIABLE => KEY, :HOME => "/home/ada" }
      key = Orchestrator::Reporters::Dashboard::ApiKey.read(env)

      assert_equal([{ VARIABLE => KEY, :HOME => "/home/ada" }, true], [env, key.usable?])
    end

    def test_puts_the_key_in_the_header_of_a_request
      request = Net::HTTP::Put.new("/api/reports")
      Orchestrator::Reporters::Dashboard::ApiKey.new(KEY).sign(request)

      assert_equal(KEY, request["X-Api-Key"])
    end

    def test_shows_a_label_in_place_of_the_key
      key = Orchestrator::Reporters::Dashboard::ApiKey.new(KEY)

      assert_equal(
        [
          "[the dashboard API key]",
          "key: [the dashboard API key]",
          "#<PokaYokeMutation::Orchestrator::Reporters::Dashboard::ApiKey [the dashboard API key]>",
  ],
        [key.to_s, "key: #{key}", key.inspect]
      )
    end

    def test_a_key_that_is_missing_empty_or_not_visible_ascii_is_unusable
      unusable = [nil, "", "two\nlines", "tab\there", "café"].reject { |text| Orchestrator::Reporters::Dashboard::ApiKey.new(text).usable? }

      assert_equal([nil, "", "two\nlines", "tab\there", "café"], unusable)
    end

    def test_a_key_with_spaces_and_symbols_is_usable
      assert_predicate(Orchestrator::Reporters::Dashboard::ApiKey.new("a key~with !all"), :usable?)
    end
  end
end
