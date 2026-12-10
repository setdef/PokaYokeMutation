# frozen_string_literal: true

require "test_helper"

class KeyTest < Minitest::Test
  def test_the_dashboard_api_key_is_not_in_the_environment_of_a_test
    refute(ENV.key?("STRYKER_DASHBOARD_API_KEY"), "The key is in the environment of the test.")
  end
end
