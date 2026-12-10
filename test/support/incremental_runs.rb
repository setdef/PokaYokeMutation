# frozen_string_literal: true

require_relative("../test_helper")
require_relative("whole_runs")
require "tmpdir"

# What the tests that run `pym verify --incremental` as a user runs it share:
# a copy of a project whose runs load the suite's heartbeat from one path, a
# run of the command in it, and what the run reported.
module IncrementalRuns
  RAN = %w[Killed Survived Timeout RuntimeError].freeze
  private_constant(:RAN)

  def self.included(base)
    base.include(WholeRuns)
  end

  # What one run of the command gave: its outcome, and how many files the
  # project's tests wrote to the folder that WORKER_RECORDS names.
  Run = Data.define(:status, :err, :report, :test_runs) do
    # Each red rabbit of the JSON log, by its ID, with its status in the log.
    def statuses
      red_rabbits.to_h { |red_rabbit| [red_rabbit["id"], red_rabbit["status"]] }
    end

    # The IDs of the red rabbits whose reason for their status says that
    # `pym` reused the result.
    def reused
      red_rabbits.filter_map do |each|
        each["id"] if each["statusReason"].to_s.start_with?("Reused from the verification of ")
      end
    end

    # The IDs of the red rabbits whose status comes only from running them
    # through the poka-yokes.
    def ran
      red_rabbits.filter_map { |red_rabbit| red_rabbit["id"] if RAN.include?(red_rabbit["status"]) }
    end

    # The IDs of the red rabbits of `file`.
    def of(file)
      report["files"][file]["mutants"].map { |red_rabbit| red_rabbit["id"] }
    end

    # The IDs of the red rabbits whose controls include the poka-yoke `id`.
    def reached_by(id)
      red_rabbits.filter_map { |red_rabbit| red_rabbit["id"] if red_rabbit["coveredBy"].to_a.include?(id) }
    end

    # The status of the red rabbit of `file` whose replacement is `replacement`.
    def status_of(file, replacement)
      report["files"][file]["mutants"].find { |red_rabbit| red_rabbit["replacement"] == replacement }["status"]
    end

    private def red_rabbits
      report["files"].values.flat_map { |file| file["mutants"] }
    end
  end
  private_constant(:Run)

  # Yields a copy of `project` and a folder for the heartbeat of the suite's
  # runs, which every run in the copy loads from one path, as a project loads
  # its files from one path from one run to the next.
  def in_project(project)
    in_copy(project) { |root| ChildRun.with_beats { |beats| yield(root, beats) } }
  end

  # Runs the command in `root` with `--incremental` and `flags`, and counts
  # the files that the project's tests wrote. `env` holds more variables for
  # the command, such as RSpecEnvironment's.
  def incremental(root, beats, env = {}, flags: [])
    Dir.mktmpdir("pym-incremental-records-") do |records|
      variables = command_environment(Dir.tmpdir, { WORKER_RECORDS: records, **env })
      command = [*requiring([]), "--incremental", "--reporters", "json", *flags]
      out, err, status = ChildRun.capture3_in(root, variables, command, beats:)

      assert_equal(0, status.exitstatus, out + err)
      Run.new(status.exitstatus, err, report_in(root), Dir.children(records).size)
    end
  end
end
