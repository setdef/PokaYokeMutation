# frozen_string_literal: true

require_relative "build_cop_step"

# Decides what the build cop does about a batch whose first bad commit is not
# right after its last good one: it bisects the commits between them, once none
# of them has a run that has not finished. A commit between whose run finished
# without passing or failing the jobs that turned trunk red is run again, until
# its run has had its attempts, and is then a person's.
class BuildCopHalve
  # +runs+ are the CommitRuns to read.
  def initialize(runs)
    @runs = runs
  end

  # The BuildCopStep for +commits+, oldest first, whose +verdicts+ are those of
  # the jobs named +failed+, when the last good commit and the first bad one
  # are at the ends of +range+.
  def call(commits, verdicts, failed, range)
    unfinished = pending(verdicts, range)
    return BuildCopStep.of(:wait, "a run of #{commits[unfinished]} has not finished") if unfinished

    middle = (range.begin + range.end) / 2
    return unsettled(commits[middle], verdicts[middle].run!, failed) if verdicts[middle].state == :unknown

    BuildCopStep.of(:bisect, between(commits, failed, range), commit: commits[middle])
  end

  private def unsettled(commit, run, failed)
    BuildCopStep.unsettled(commit, run, failed, @runs.attempts(run))
  end

  private def pending(verdicts, range)
    ((range.begin + 1)...(range.end)).find { |index| verdicts[index].state == :pending }
  end

  private def between(commits, failed, range)
    "#{commits[range.begin]} passed #{failed.join(', ')} and #{commits[range.end]} failed; " \
      "#{range.end - range.begin - 1} commits between"
  end
end
