# frozen_string_literal: true

# What the build cop is to do next: +action+ is :none, :wait, :bisect, :rerun,
# :revert, :stuck, or :unjudgeable, a red run that a person is to read because
# no bisection can blame a commit for it; +commit+ is the commit to bisect or
# revert, +run+ the run to run again or to read, and +reason+ says why, for a
# person.
class BuildCopStep < Data.define(:action, :commit, :run, :reason)
  # How many attempts a run gets: its first, and two reruns of its failed
  # jobs.
  ATTEMPTS = 3
  public_constant(:ATTEMPTS)

  # A step of the given +action+, with +commit+ and +run+ when it has them.
  def self.of(action, reason, commit: nil, run: nil)
    new(action:, commit:, run:, reason:)
  end

  # The step for the +run+ of +commit+ whose failed jobs are to run again
  # for the reason +again+, while +attempts+, the attempts the run has had, are
  # fewer than ATTEMPTS. Otherwise it is a person's, and the step says +why+,
  # which begins with the run.
  def self.rerun(commit, run, attempts, again, why)
    return of(:rerun, again, commit:, run: run.id) if attempts < ATTEMPTS

    limit = "the build cop runs a run's failed jobs again only until the run has #{ATTEMPTS} attempts"
    of(:stuck, "#{why}, and #{limit}, so it reverts nothing")
  end

  # The step for the +run+ of +commit+, which +told+ names, that failed with no
  # job that ran and failed, only +names+, jobs that no runner took, and has
  # had +attempts+ attempts.
  def self.stranded(told, commit, run, names, attempts)
    stranded = "#{told} has #{names.join(', ')}, which never got a runner"
    rerun(commit, run, attempts, "#{stranded}, so its failed jobs run again", stranded)
  end

  # The step for the +run+ of +commit+ that finished without passing or
  # failing a job named in +failed+, as when no runner took one or a job it
  # needs failed, which has had +attempts+ attempts: its failed jobs run again
  # until it has all that it gets, and then it is a person's. A run that
  # finished green has no failed job, and the API refuses to run again what
  # did not fail.
  def self.unsettled(commit, run, failed, attempts)
    told = "run #{run.id} of #{commit} finished without passing or failing #{failed.join(', ')}"
    return of(:stuck, "#{told}, and is green, so it has no failed job to run again") if run.conclusion == "success"

    rerun(commit, run, attempts, "#{told}; its failed jobs run again", told)
  end

  # Whether the step changes something: a run runs again, or a commit is
  # reverted.
  def acts?
    %i[rerun revert].include?(action)
  end

  # The lines GITHUB_OUTPUT takes.
  def to_output
    "action=#{action}\ncommit=#{commit}\nrun=#{run}\nreason=#{reason}\n"
  end

  # @dynamic action, commit, run, reason
end
