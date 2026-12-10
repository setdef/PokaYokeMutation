# frozen_string_literal: true

require_relative("../../../../support/ci_environments")
require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/dashboard/failure"
require "pym/orchestrator/reporters/dashboard/providers"

module PokaYokeMutation
  # Checks which CI provider the environment shows, and the project and version
  # that each of the providers reads from it: Travis CI, CircleCI, and GitHub
  # Actions, the providers that the Stryker dashboard page lists for Stryker.
  class DashboardProvidersTest < Minitest::Test
    Reporters = Orchestrator::Reporters
    private_constant(:Reporters)

    parallelize_me!

    include CIEnvironments

    def detect(env)
      Reporters::Dashboard::Providers.detect(env.transform_keys(&:to_s))
    end

    def test_no_provider_gives_neither_a_project_nor_a_version
      provider = detect({ :HOME => "/home/ada" })

      assert_equal([nil, nil], [provider.project, provider.version])
    end

    def test_a_mark_with_an_empty_value_names_no_provider
      provider = detect({ :CIRCLECI => "", :GITHUB_ACTION => "" })

      assert_instance_of(Reporters::Dashboard::NoProvider, provider)
    end

    def test_the_marks_name_each_provider_and_travis_comes_before_circleci_before_github
      names = [TRAVIS, CIRCLE, GITHUB, TRAVIS.merge(CIRCLE, GITHUB), CIRCLE.merge(GITHUB)].map do |env|
        detect(env).class.name
      end

      assert_equal(
        %w[Travis CircleCI GitHubActions Travis CircleCI].map { |name| "#{Reporters::Dashboard}::#{name}" },
        names
      )
    end

    def test_travis_gives_the_slug_on_github
      assert_equal("github.com/acme/shop", detect(TRAVIS).project)
    end

    def test_travis_without_a_slug_gives_no_project
      assert_nil(detect(TRAVIS.merge(:TRAVIS_REPO_SLUG => "")).project)
    end

    def test_travis_gives_the_branch_of_a_pull_request_before_the_branch
      env = TRAVIS.merge(:TRAVIS_PULL_REQUEST_BRANCH => "feat/logging", :TRAVIS_BRANCH => "main")

      assert_equal("feat/logging", detect(env).version)
    end

    def test_travis_gives_the_branch_when_the_branch_of_a_pull_request_is_empty
      env = TRAVIS.merge(:TRAVIS_PULL_REQUEST_BRANCH => "", :TRAVIS_BRANCH => "main")

      assert_equal("main", detect(env).version)
    end

    def test_travis_without_a_branch_gives_no_version
      assert_nil(detect(TRAVIS).version)
    end

    def test_circleci_gives_the_host_of_a_git_address_and_the_user_and_repository
      assert_equal("github.com/acme/shop", detect(CIRCLE).project)
    end

    def test_circleci_gives_the_host_of_a_web_address
      env = CIRCLE.merge(:CIRCLE_REPOSITORY_URL => "https://bitbucket.org/acme/shop")

      assert_equal("bitbucket.org/acme/shop", detect(env).project)
    end

    def test_circleci_stops_for_an_address_with_no_host
      ["https:///acme/shop", "git@:acme/shop", "acme/shop"].each do |url|
        error = assert_raises(Reporters::Dashboard::Failure) { detect(CIRCLE.merge(:CIRCLE_REPOSITORY_URL => url)).project }

        assert_equal(%(The environment variable "CIRCLE_REPOSITORY_URL" has no host: #{url.inspect}.), error.message)
      end
    end

    def test_circleci_stops_for_a_missing_variable
      CIRCLE.each_key.reject { |name| name == :CIRCLECI }
        .each do |name|
        error = assert_raises(Reporters::Dashboard::Failure) { detect(CIRCLE.except(name)).project }

        assert_equal(%(The environment variable "#{name}" is missing.), error.message)
      end
    end

    def test_circleci_gives_the_number_of_a_pull_request_before_the_branch_before_the_tag
      versions = [
        { :CIRCLE_PR_NUMBER => "12", :CIRCLE_BRANCH => "main", :CIRCLE_TAG => "v1" },
        { :CIRCLE_PR_NUMBER => "", :CIRCLE_BRANCH => "main", :CIRCLE_TAG => "v1" },
        { :CIRCLE_BRANCH => "", :CIRCLE_TAG => "v1" },
        { :CIRCLE_TAG => "" },
      ].map { |extra| detect(CIRCLE.merge(extra)).version }

      assert_equal(["12", "main", "v1", nil], versions)
    end

    def test_github_gives_the_repository_on_github
      assert_equal("github.com/acme/shop", detect(GITHUB).project)
    end

    def test_github_gives_the_name_of_a_branch_with_its_slashes
      assert_equal("feat/logging", detect(GITHUB.merge(:GITHUB_REF => "refs/heads/feat/logging")).version)
    end

    def test_github_gives_the_name_of_a_tag
      assert_equal("v1.2.0", detect(GITHUB.merge(:GITHUB_REF => "refs/tags/v1.2.0")).version)
    end

    def test_github_gives_the_number_of_a_pull_request
      assert_equal("PR-12", detect(GITHUB.merge(:GITHUB_REF => "refs/pull/12/merge")).version)
    end

    def test_github_gives_an_empty_version_for_an_empty_ref
      assert_equal("", detect(GITHUB.merge(:GITHUB_REF => "")).version)
    end

    def test_github_stops_for_a_missing_variable
      messages = %i[GITHUB_REPOSITORY GITHUB_REF].map do |name|
        provider = detect(GITHUB.except(name))
        assert_raises(Reporters::Dashboard::Failure) { (name == :GITHUB_REF) ? provider.version : provider.project }
          .message
      end

      missing = %w[GITHUB_REPOSITORY GITHUB_REF].map { |name| %(The environment variable "#{name}" is missing.) }

      assert_equal(missing, messages)
    end
  end
end
