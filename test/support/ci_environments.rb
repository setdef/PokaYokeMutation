# frozen_string_literal: true

require_relative("../test_helper")

# The environments that Travis CI, CircleCI, and GitHub Actions give a run, as
# far as the dashboard reporter reads them, with symbols for names. A test
# turns the names to strings before it gives one to the code.
module CIEnvironments
  TRAVIS = { HAS_JOSH_K_SEAL_OF_APPROVAL: "true", TRAVIS_REPO_SLUG: "acme/shop" }.freeze
  CIRCLE = {
    CIRCLECI: "true",
    CIRCLE_REPOSITORY_URL: "git@github.com:acme/shop.git",
    CIRCLE_PROJECT_USERNAME: "acme",
    CIRCLE_PROJECT_REPONAME: "shop",
  }.freeze
  GITHUB = { GITHUB_ACTION: "__run", GITHUB_REPOSITORY: "acme/shop", GITHUB_REF: "refs/heads/feat/logging" }.freeze
  # Every one of those variables, unset, for a process that must find none of
  # the three providers.
  CLEARED = TRAVIS.merge(CIRCLE, GITHUB).transform_values { nil }
  CLEARED.freeze
  public_constant(:TRAVIS, :CIRCLE, :GITHUB, :CLEARED)
end
