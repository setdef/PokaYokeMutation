# frozen_string_literal: true

require_relative "support/github_api_case"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../tasks/github_api"

# What CI's scripts do around each request to GitHub's API, as CONTRIBUTING.md's
# Security section has a program do before a network request: say on standard
# error what it asks, and give the request a time limit. FakeGitHub stands in
# for GitHub, at its paths.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares.
class GitHubAPIRequestTest < Minitest::Test
  include GitHubAPICase

  def test_says_on_standard_error_what_it_asks_before_each_request
    github = FakeGitHub.new(RUN => [502, "Bad Gateway"])
    failing(github)

    expected = ["Asking GitHub: GET #{FakeGitHub::API}#{RUN}"] * 4

    assert_equal(expected, github.announcements)
  end

  def test_announces_a_request_that_never_gets_an_answer
    github = FakeGitHub.new(RUN => -> { raise(Net::ReadTimeout) })
    failing(github)

    assert_equal(["Asking GitHub: GET #{FakeGitHub::API}#{RUN}"] * 4, github.announcements)
  end

  def test_gives_each_request_a_time_limit_to_connect_and_to_read
    github = FakeGitHub.new(RUN => [502, "Bad Gateway"])
    failing(github)

    given = github.options.map { |options| options.slice(:open_timeout, :read_timeout) }

    assert_equal([{ open_timeout: 15, read_timeout: 30 }] * 4, given)
  end
end
