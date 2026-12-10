# frozen_string_literal: true

require_relative "build_cop_step"

# Decides what the build cop does about a red run on trunk whose failed jobs
# are all ones that a trial can't judge (see CommitRuns), such as the release
# job. A trial passes such a job whatever its commit did, so bisecting the
# run's batch would blame the batch's newest commit for a failure that may be
# GitHub's or a token's.
#
# The failed jobs run again first, as any failed job does, so that a flake
# blames nobody. When they fail again, the cop reverts nothing and leaves the
# run to a person.
class BuildCopUnjudgeable
  # +runs+ are the CommitRuns to read.
  def initialize(runs)
    @runs = runs
  end

  # The BuildCopStep for the +run+ of +commit+, when +failed+ are the names of
  # the jobs that failed, each one that a trial can't judge.
  def call(commit, run, failed)
    return rerun(commit, run, failed) unless @runs.failed_again?(run, failed)

    reason = "run #{run.id} of #{commit} failed #{failed.join(', ')} again on attempt #{run.run_attempt}, " \
      "which a trial of a commit passes whatever the commit did, so a bisection can't tell which commit " \
      "caused it, and the build cop reverts nothing"
    BuildCopStep.of(:unjudgeable, reason, commit:, run: run.id)
  end

  private def rerun(commit, run, failed)
    names = failed.join(", ")
    reason = "run #{run.id} of #{commit} failed #{names}, which a trial can't judge, so its failed jobs run again " \
      "before the run is left to a person"
    attempts = @runs.attempts(run)
    why = "run #{run.id} of #{commit} failed #{names}, and its #{attempts - 1} reruns ended without passing or failing"
    BuildCopStep.rerun(commit, run, attempts, reason, why)
  end
end
