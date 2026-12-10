# frozen_string_literal: true

require_relative "../json_reader"

class GitHubAPI
  # One job of a run, as GitHub's API gives it: the members that the build cop
  # reads. Two jobs with equal members are equal.
  #
  # +name+:: the job's name, as the workflow gives it
  # +conclusion+:: how a finished job ended, such as +success+ or +skipped+,
  #                and nil until then
  # +run_attempt+:: which attempt of the run the job belongs to, from 1
  # +runnerless+:: whether no runner took the job: GitHub cancels such a job,
  #                and it has no runner's name and no steps
  class Job < Data.define(:name, :conclusion, :run_attempt, :runnerless)
    # Reads a job from +object+, one item of what GitHub's API answers with.
    # Raises GitHubAPI::Error for a missing member, and for one of another
    # kind.
    def self.from_api(object)
      reader = JSONReader.new(object, "GitHub's API answered a job", Error)
      conclusion = reader.string_or_nil("conclusion")
      no_runner = reader.string_or_nil("runner_name").to_s.empty?
      no_steps = reader.objects("steps").empty?
      new(
        name: reader.string("name"),
        conclusion:,
        run_attempt: reader.integer("run_attempt"),
        runnerless: conclusion == "cancelled" && no_runner && no_steps
      )
    end

    # Whether no runner took the job.
    def runnerless?
      runnerless
    end

    # @dynamic name, conclusion, run_attempt, runnerless
  end
end
