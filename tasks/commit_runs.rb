# frozen_string_literal: true

require_relative "run_attempts"

# What the runs of ci.yml say about each commit of trunk: which commits a run
# on trunk passed, which it failed, and whether the jobs that failed in one
# run passed, failed, or never ran in the newest run of another commit.
#
# BuildCop reads the runs through this class, and decides what to do about
# them. A run is a GitHubAPI::Run, and a RunAttempts reads each run's jobs
# from the API once.
class CommitRuns
  # The verdict on one commit: +state+ is :good, :bad, :pending, :unknown, or
  # :none, and +run+ is the run it rests on, which :none has not got.
  class Verdict < Data.define(:state, :run)
    # The run that the verdict rests on. Raises for a verdict that has none.
    def run!
      run or raise(KeyError, "a verdict of #{state} rests on no run")
    end

    # @dynamic state, run
  end

  # The events whose runs check out their commit itself. A pull request's run
  # checks out a merge, and says nothing of the commit.
  EVENTS = %w[push workflow_dispatch].freeze
  private_constant(:EVENTS)

  # The conclusions of a run or a job that count as a failure. A conclusion of
  # canceled, skipped, or neutral is not one, and action_required is a run that
  # has not finished: it waits for a person's approval.
  FAILURES = %w[failure timed_out].freeze
  private_constant(:FAILURES)

  # The conclusion of a run or a job that waits for a person's approval.
  APPROVAL = "action_required"
  private_constant(:APPROVAL)

  # The jobs that a trial of one commit can't judge. The release job calls
  # Cutter's workflow, which on a bisect branch passes with a notice and calls
  # no API, so a trial passes it whatever the commit did.
  UNJUDGEABLE = ["release / release"].freeze
  private_constant(:UNJUDGEABLE)

  # The branch whose runs are trunk's.
  TRUNK = "trunk"
  private_constant(:TRUNK)

  # +runs+ are the runs of ci.yml, and +github+ the GitHubAPI that reads each
  # run's jobs.
  def initialize(runs, github)
    @by_commit = runs.select { |run| EVENTS.include?(run.event) }
      .group_by(&:head_sha)
    @attempts = RunAttempts.new(runs, github)
  end

  # Whether a run on trunk passed every job it has for +commit+. A run with a
  # job skipped says nothing of what a full run covers.
  def green_on_trunk?(commit)
    trunk_runs(commit).any? { |run| green?(run) }
  end

  # The newest run on trunk for +commit+ that failed, or nil, as the latest
  # of its attempts that passed or failed says: a newer push can cancel a
  # rerun that waits, and the jobs of a canceled attempt never ran again. The
  # run is the attempt that failed, so its number may be less than the number
  # of attempts that +attempts+ gives.
  def red_run(commit)
    trunk_runs(commit).lazy
      .map { |run| @attempts.judging(run) }
      .find { |judged| failed?(judged) }
  end

  # How many attempts +run+ has had, the latest, which may be going or
  # canceled, included.
  def attempts(run)
    @attempts.count(run)
  end

  # The first of +commits+ with a run on trunk that is on a rerun that has not
  # finished, which may clear the failure of its earlier attempt, or nil.
  def running_again(commits)
    commits.find do |commit|
      @by_commit.fetch(commit, []).any? do |run|
        run.head_branch == TRUNK && run.run_attempt > 1 && run.status != "completed"
      end
    end
  end

  # The names of the jobs that failed in +run+.
  def failed_jobs(run)
    jobs(run).filter_map { |job| job.name if failed?(job) }
  end

  # The jobs named in +names+ that a trial can judge, which leaves out each
  # job that a trial of a commit passes whatever the commit did.
  def judgeable(names)
    names - UNJUDGEABLE
  end

  # Whether a job of +run+ named in +names+ failed on a second attempt or
  # later, which tells a failure from a flake.
  def failed_again?(run, names)
    jobs(run).any? { |job| names.include?(job.name) && failed?(job) && job.run_attempt > 1 }
  end

  # The names of the jobs of +run+ that no runner took: GitHub cancels such a
  # job, and a run that failed with only those has no failure of any commit.
  def runnerless_jobs(run)
    jobs(run).filter_map { |job| job.name if job.runnerless? }
  end

  # The Verdict for +commit+'s newest run that was not canceled, by the jobs
  # named +failed+. With +only+, the runs counted are those on branches that
  # start with it.
  def verdict(commit, failed, only: nil)
    run = newest(commit) { |candidate| only.nil? || candidate.head_branch.to_s.start_with?(only) }
    return Verdict.new(:none, nil) unless run

    Verdict.new(state(run, failed), run)
  end

  # The state of +commit+'s newest run on trunk that was not canceled, as a
  # whole: :good when every job passed, :bad when it failed, :pending when it
  # has not finished, :unknown when it ended without either, and :none when it
  # has no run.
  def state_on_trunk(commit)
    run = newest(commit) { |candidate| candidate.head_branch == TRUNK }
    return :none unless run
    return :pending if unfinished?(run)
    return :bad if failed?(run)

    green?(run) ? :good : :unknown
  end

  private def newest(commit, &)
    runs = @by_commit.fetch(commit, []).select(&)
    runs.filter_map { |run| (run.conclusion == "cancelled") ? uncanceled(run) : run }
      .max_by(&:id)
  end

  private def uncanceled(run)
    judged = @attempts.judging(run)
    judged unless judged.conclusion == "cancelled"
  end

  private def state(run, failed)
    return :pending if unfinished?(run)

    mine = jobs(run).select { |job| failed.include?(job.name) }
    return :bad if mine.any? { |job| failed?(job) }
    return :good if passed?(mine, failed)

    :unknown
  end

  private def passed?(jobs, names)
    jobs.size == names.size && jobs.all? { |job| job.conclusion == "success" }
  end

  private def green?(run)
    return false unless run.conclusion == "success"

    all = jobs(run)
    all.any? && all.all? { |job| job.conclusion == "success" }
  end

  private def trunk_runs(commit)
    runs = @by_commit.fetch(commit, []).select { |run| run.head_branch == TRUNK && finished?(run) }
    runs.sort_by { |run| -run.id }
  end

  private def failed?(run_or_job)
    FAILURES.include?(run_or_job.conclusion)
  end

  private def finished?(run)
    run.status == "completed" && run.conclusion != APPROVAL
  end

  # A run that is going, or that has a job waiting for a person's approval.
  private def unfinished?(run)
    !finished?(run) || jobs(run).any? { |job| job.conclusion == APPROVAL }
  end

  private def jobs(run)
    @attempts.jobs(run)
  end
end
