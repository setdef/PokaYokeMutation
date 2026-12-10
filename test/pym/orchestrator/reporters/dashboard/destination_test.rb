# frozen_string_literal: true

require_relative("../../../../support/ci_environments")
require_relative("../../../../support/dashboard_settings")
require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/dashboard/destination"
require "pym/orchestrator/reporters/dashboard/failure"

module PokaYokeMutation
  # Checks where on the dashboard a report goes: the options first, then what
  # the environment of a CI provider gives, then nowhere.
  class DashboardDestinationTest < Minitest::Test
    parallelize_me!

    include CIEnvironments

    BASE = "https://dashboard.stryker-mutator.io"
    private_constant(:BASE)

    def url(env: {}, **)
      Orchestrator::Reporters::Dashboard::Destination.new(DashboardSettings.new(**), env.transform_keys(&:to_s)).url
    end

    def test_adds_the_path_of_a_report_to_the_base_url_and_leaves_the_slashes_of_the_project_and_the_version
      assert_equal(
        "#{BASE}/api/reports/github.com/acme/shop/feat/logging",
        url(dashboard_project: "github.com/acme/shop", dashboard_version: "feat/logging")
      )
    end

    def test_escapes_every_other_character_of_the_version_that_a_path_cant_hold
      assert_equal(
        "#{BASE}/api/reports/github.com/acme/shop/v1.0/my%20fix%3F%23%25",
        url(dashboard_project: "github.com/acme/shop", dashboard_version: "v1.0/my fix?#%")
      )
    end

    def test_escapes_every_other_character_of_the_project_that_a_path_cant_hold
      assert_equal(
        "#{BASE}/api/reports/evil.example/x%3Fy%3D1%23z/v%201/a%3Fb?module=m",
        url(dashboard_project: "evil.example/x?y=1#z", dashboard_version: "v 1/a?b", dashboard_module: "m")
      )
    end

    def test_takes_the_project_and_the_version_from_the_environment_of_the_provider
      assert_equal("#{BASE}/api/reports/github.com/acme/shop/feat/logging", url(env: GITHUB))
    end

    def test_an_option_comes_before_the_environment
      assert_equal(
        "#{BASE}/api/reports/github.com/acme/other/feat/logging",
        url(env: GITHUB, dashboard_project: "github.com/acme/other")
      )
    end

    def test_goes_nowhere_without_a_project_or_without_a_version
      nowhere = [
        url(dashboard_version: "main"),
        url(dashboard_project: "github.com/acme/shop"),
        url(dashboard_project: "", dashboard_version: "main"),
        url(dashboard_project: "github.com/acme/shop", dashboard_version: ""),
      ]

      assert_equal([nil, nil, nil, nil], nowhere)
    end

    def test_an_empty_option_is_not_filled_in_from_the_environment
      assert_nil(url(env: GITHUB, dashboard_project: ""))
    end

    def test_adds_the_module_as_a_query_with_every_unsafe_character_escaped
      assert_equal(
        "#{BASE}/api/reports/github.com/acme/shop/main?module=my%20module%26more",
        url(dashboard_project: "github.com/acme/shop", dashboard_version: "main", dashboard_module: "my module&more")
      )
    end

    def test_an_empty_module_adds_no_query
      assert_equal(
        "#{BASE}/api/reports/github.com/acme/shop/main",
        url(dashboard_project: "github.com/acme/shop", dashboard_version: "main", dashboard_module: "")
      )
    end

    def test_adds_the_path_after_the_path_of_the_base_url
      assert_equal(
        "http://127.0.0.1:8080/proxy/api/reports/github.com/acme/shop/main",
        url(dashboard_project: "github.com/acme/shop", dashboard_version: "main", dashboard_base_url: "http://127.0.0.1:8080/proxy")
      )
    end

    def test_a_base_url_that_ends_in_a_slash_adds_no_second_one
      assert_equal(
        "https://stryker-dashboard-acceptance.azurewebsites.net/api/reports/github.com/acme/shop/main",
        url(
          dashboard_project: "github.com/acme/shop",
          dashboard_version: "main",
          dashboard_base_url: "https://stryker-dashboard-acceptance.azurewebsites.net/"
        )
      )
    end

    def test_leaves_the_user_and_the_password_of_the_base_url_out
      assert_equal(
        "https://dash.test/proxy/api/reports/github.com/acme/shop/main",
        url(
          dashboard_project: "github.com/acme/shop",
          dashboard_version: "main",
          dashboard_base_url: "https://me:hunter2@dash.test/proxy/"
        )
      )
    end

    def test_stops_when_the_provider_lacks_a_variable
      error = assert_raises(Orchestrator::Reporters::Dashboard::Failure) { url(env: GITHUB.except(:GITHUB_REPOSITORY)) }

      assert_equal('The environment variable "GITHUB_REPOSITORY" is missing.', error.message)
    end
  end
end
