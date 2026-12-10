# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/dashboard/base_url"

module PokaYokeMutation
  # Checks what the dashboard's address keeps: its path, and neither a user, a
  # password, nor a slash at its end.
  class DashboardBaseUrlTest < Minitest::Test
    parallelize_me!

    def test_leaves_the_user_the_password_and_the_last_slash_out_and_keeps_the_rest
      address = Orchestrator::Reporters::Dashboard::BaseUrl.new("http://me:hunter2@dash.test:8080/proxy/")

      assert_equal("http://dash.test:8080/proxy", address.to_s)
    end

    def test_leaves_an_address_with_neither_as_it_is
      assert_equal("https://dash.test", Orchestrator::Reporters::Dashboard::BaseUrl.new("https://dash.test").to_s)
    end
  end
end
