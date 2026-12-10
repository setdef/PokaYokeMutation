# frozen_string_literal: true

require_relative "github_api"

# The attempts of runs of one workflow. Running the failed jobs of a run again
# makes the next attempt of the same run, and GitHub's list of runs gives only
# a run's latest attempt, so this class reads an earlier attempt, and the jobs
# of one, from the API when a caller needs it, and each run's jobs once.
class RunAttempts
  # The conclusions of an attempt that passed or failed. An attempt that ended
  # canceled, skipped, or neutral is neither.
  COUNTED = %w[success failure timed_out].freeze
  private_constant(:COUNTED)

  # +runs+ are the latest attempts of the runs, and +github+ the GitHubAPI that
  # reads the rest.
  def initialize(runs, github)
    @latest = runs.to_h { |run| [run.id, run] }
    @github = github
    @jobs = {}
  end

  # How many attempts +run+ has had, the latest, which may be going or
  # canceled, included.
  def count(run)
    @latest.fetch(run.id, run).run_attempt
  end

  # The attempt that judges +run+, which is the run itself unless its attempt
  # ended without passing or failing: then the latest before it that did, or
  # the first, since a newer push can cancel a rerun that waits, and the jobs
  # of a canceled attempt never ran again.
  def judging(run)
    run = @github.attempt(run, run.run_attempt - 1) until run.run_attempt == 1 || COUNTED.include?(run.conclusion)
    run
  end

  # The jobs of the attempt that +run+ is, read once.
  def jobs(run)
    @jobs[[run.id, run.run_attempt]] ||= read(run)
  end

  private def read(run)
    (run.run_attempt == count(run)) ? @github.jobs(run) : @github.attempt_jobs(run)
  end
end
