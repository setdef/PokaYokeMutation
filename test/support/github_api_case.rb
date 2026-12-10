# frozen_string_literal: true

require_relative "fake_github"

# What the tests of GitHubAPI share: the path of one run, which FakeGitHub
# serves, a GitHubAPI that reads from FakeGitHub without pausing between
# requests, and the error that a read of that run raises.
module GitHubAPICase
  RUN = "/repos/setdef/PokaYokeMutation/actions/runs/1"
  public_constant(:RUN)

  private def reading(github)
    github.serving do
      yield(GitHubAPI.new(repository: "setdef/PokaYokeMutation", token: "secret", api: FakeGitHub::API, pause: 0))
    end
  end

  private def failing(github)
    assert_raises(GitHubAPI::Error) { reading(github) { |api| api.get("actions/runs/1") } }
  end
end
