# frozen_string_literal: true

require_relative "build_cop_case"

# Runs of ci.yml and fast.yml on trunk that have had several attempts, as
# GitHub's API gives them: the run's own members are the latest attempt's, and
# each earlier attempt is a run of its own at the run's path and the attempt's
# number. A conclusion of nil is an attempt that is going.
module BuildCopAttempts
  include BuildCopCase

  # A job that no runner took, which GitHub cancels: it has no runner's name
  # and no steps.
  def runnerless_job(name, attempt = 1)
    job(name, "cancelled", attempt).merge(runner_name: nil, steps: [])
  end

  # A run of ci.yml that has had one attempt for each of +conclusions+.
  def run_again(name, id, *conclusions)
    attempts = conclusions.each_with_index.to_h do |conclusion, index|
      [index + 1, ci_run(name, id, conclusion, run_attempt: index + 1, jobs: [job(FAILED, conclusion, index + 1)])]
    end
    attempts.delete(conclusions.size).merge(attempts:)
  end

  # A run of fast.yml that has had one attempt for each of +conclusions+.
  def fast_again(name, id, *conclusions)
    attempts = conclusions.each_with_index.to_h do |conclusion, index|
      jobs = [job(FAST_FAILED, conclusion, index + 1)]
      [index + 1, fast_run(name, id, conclusion, run_attempt: index + 1, jobs:)]
    end
    attempts.delete(conclusions.size).merge(attempts:)
  end
end
