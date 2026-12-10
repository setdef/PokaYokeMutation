# frozen_string_literal: true

require_relative("../report_schema")
require_relative("../support/fake_dashboard")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, with the dashboard reporter, against a
# dashboard on the loopback address. The project's test fails when the API key
# is in its environment, so a run that ends with status 0 shows that no
# process the run started got the key.
class EndToEndDashboardTest < Minitest::Test
  include ReportSchema
  include WholeRuns

  parallelize_me!

  KEY = "0b0d9f0c-secret"
  PROJECT = %w[sample_project dashboard_key_project].freeze
  FLAGS = %w[
    --scope
    lib/shop/price.rb
    --reporters
    json,clear-text,dashboard
    --dashboard.project
    github.com/acme/shop
  ].freeze
  private_constant(:KEY, :PROJECT, :FLAGS)

  def sent(scenario, version, requires: [])
    flags = [*FLAGS, "--dashboard.base-url", FakeDashboard.url(scenario), "--dashboard.version", version]
    outcome = shared_run(PROJECT, *flags, env: { STRYKER_DASHBOARD_API_KEY: KEY }, requires:)
    [outcome, FakeDashboard.requests("/#{scenario}/api/reports/github.com/acme/shop/#{version}")]
  end

  def test_a_run_sends_its_report_with_the_key_and_the_projects_poka_yokes_never_see_the_key
    outcome, requests = sent("ok", "forks")
    request = requests.first

    assert_equal(
      [0, "PUT", KEY, outcome.report],
      [outcome.status, request.verb, request.headers[:"x-api-key"], JSON.parse(request.body)]
    )
    assert_valid_report(JSON.parse(request.body))
  end

  def test_a_run_where_ruby_has_no_fork_keeps_the_key_from_every_fresh_process_too
    outcome, requests = sent("ok", "fresh", requires: [WITHOUT_FORK])

    assert_equal([0, 1], [outcome.status, requests.size])
  end

  def test_a_run_says_what_it_sends_before_it_sends_it_and_where_the_report_is_after
    outcome, = sent("ok", "says")

    assert_match(
      %r{^Sending the log to the dashboard: PUT http://\S+/ok/api/reports/github.com/acme/shop/says },
      outcome.err
    )
    assert_includes(outcome.err, "Log available at: https://dashboard.test/reports/shop\n")
  end

  def test_a_run_that_the_dashboard_refuses_says_why_ends_as_it_would_have_and_never_prints_the_key
    outcome, = sent("unauthorized", "refused")

    assert_equal([0, false, false], [outcome.status, outcome.out.include?(KEY), outcome.err.include?(KEY)])
    assert_includes(outcome.err, "pym couldn't send the log to the dashboard. The dashboard answered 401 Unauthorized")
  end

  def test_a_run_takes_the_project_and_the_version_from_the_environment_of_github_actions
    github = { GITHUB_ACTION: "__run", GITHUB_REPOSITORY: "acme/shop", GITHUB_REF: "refs/pull/12/merge" }
    flags = %w[--scope lib/shop/price.rb --reporters dashboard --dashboard.base-url]
    outcome = shared_run(PROJECT, *flags, FakeDashboard.url("ok"), env: { STRYKER_DASHBOARD_API_KEY: KEY, **github })

    assert_equal([0, 1], [outcome.status, FakeDashboard.requests("/ok/api/reports/github.com/acme/shop/PR-12").size])
  end
end
