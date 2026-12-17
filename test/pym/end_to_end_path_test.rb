# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")
require "pym/shared_kernel/verification/project/ruby"
require "pym/shared_kernel/verification/project/search_path"
require "rbconfig"

# Runs `pym verify` as the app runs it under Fledge's launcher, which puts the
# app's Ruby first on the PATH: the command's PATH starts with the folder of
# the Ruby that runs `pym`, and the launcher's variable holds the PATH that the
# person started with, which starts with the folder of the project's Ruby. A
# poka-yoke of the project fails in every process that runs it, the green
# rabbit test's included, unless the process has that PATH and finds the
# project's Ruby when it starts `ruby` by name, on the path that forks, where
# the system has fork, and on the path with no fork.
class EndToEndPathTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  PROJECT = "path_project"
  Project = PokaYokeMutation.const_get(:SharedKernel)::Verification::Project
  private_constant(:PROJECT, :Project)

  def started_with
    [File.dirname(Project::Ruby.of(ENV).path), ENV.fetch("PATH")].join(File::PATH_SEPARATOR)
  end

  def app_launched_with
    [File.dirname(RbConfig.ruby), ENV.fetch("PATH")].join(File::PATH_SEPARATOR)
  end

  def verified(requires: [])
    env = {
      PATH: app_launched_with,
      PYM_PROJECT_SEARCH_PATH: started_with,
      EXPECTED_PATH: started_with,
      EXPECTED_RUBY: Project::Ruby.of(ENV).path,
    }
    run_in_copy(PROJECT, env:, requires:)
  end

  def test_every_process_that_runs_the_poka_yokes_has_the_path_that_the_person_started_pym_with
    outcome = verified

    assert_equal(0, outcome.status, outcome.err)
  end

  def test_where_ruby_has_no_fork_every_fresh_process_has_that_path_too
    outcome = verified(requires: Process.respond_to?(:fork) ? [WITHOUT_FORK] : [])

    assert_equal(0, outcome.status, outcome.err)
  end
end
