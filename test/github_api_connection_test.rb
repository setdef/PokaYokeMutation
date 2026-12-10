# frozen_string_literal: true

require_relative "support/github_api_case"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../tasks/github_api"

# How CI's scripts read GitHub's API when the connection to it stalls or
# drops: again after a pause, as for an answer that GitHub fails on its side,
# and then an error that says what failed. FakeGitHub stands in for GitHub, at
# its paths.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares.
class GitHubAPIConnectionTest < Minitest::Test
  include GitHubAPICase

  FAILURES = [
    Net::OpenTimeout,
    Net::ReadTimeout,
    Errno::ECONNRESET,
    Errno::ECONNREFUSED,
    Errno::ETIMEDOUT,
    Errno::EHOSTUNREACH,
    Errno::EPIPE,
    SocketError,
    EOFError,
    OpenSSL::SSL::SSLError,
    Net::HTTPBadResponse,
  ].freeze
  private_constant(:FAILURES)

  def test_asks_again_after_a_connection_that_stalls_drops_or_breaks_the_protocol
    FAILURES.each do |error|
      calls = 0
      github = FakeGitHub.new(RUN => -> { ((calls += 1) == 1) ? raise(error) : [200, '{"id":1}'] })

      assert_equal(1, reading(github) { |api| api.get("actions/runs/1") }["id"], error.name)
      assert_equal(2, github.requests.size, error.name)
    end
  end

  def test_gives_up_on_a_connection_that_never_answers_and_says_what_failed
    github = FakeGitHub.new(RUN => -> { raise(Net::ReadTimeout) })
    error = failing(github)

    assert_includes(error.message, "no answer for GET #{FakeGitHub::API}#{RUN} after 4 attempts: Net::ReadTimeout")
    assert_equal(4, github.requests.size)
  end

  def test_does_not_ask_again_after_an_error_that_is_no_failure_of_the_connection
    github = FakeGitHub.new(RUN => -> { raise(ArgumentError, "a bug") })

    assert_raises(ArgumentError) { reading(github) { |api| api.get("actions/runs/1") } }
    assert_equal(1, github.requests.size)
  end
end
