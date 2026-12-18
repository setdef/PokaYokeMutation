# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")
require "fileutils"
require "tmpdir"

# Runs `pym verify` as a user runs it, on the sample project with its Minitest
# tests and with its RSpec specs, with max-test-runner-reuse at 1 and at
# REUSE, one red rabbit test at a time. Each poka-yoke writes down which
# process ran it and which red rabbit was active, so the records show which
# red rabbit tests ran in one process. The sample's poka-yokes leave nothing
# behind, so a red rabbit gets the same status either way: the red rabbit that
# loops gets Timeout from the hit limit at REUSE, and from its time limit at 1.
# Each runs on the path that forks, where the system has fork, and on the path
# with no fork.
class EndToEndMaxTestRunnerReuseTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  REUSE = 2
  PROJECTS = { minitest: "sample_project", rspec: %w[sample_project sample_rspec_project] }.freeze
  # Appended to the helper that each project's poka-yokes require: it writes
  # an empty file, named for the process and the active red rabbit, before
  # each poka-yoke.
  RECORDING = {
    minitest: ["test/test_helper.rb", <<~RUBY],
      module RecordsTheProcess
        def before_setup
          super
          File.write(File.join(ENV.fetch("PROCESS_RECORDS"), "\#{Process.pid}-\#{::PokaYokeMutation::Active.id}"), "")
        end
      end
      Minitest::Test.prepend(RecordsTheProcess)
    RUBY
    rspec: ["spec/spec_helper.rb", <<~RUBY],
      RSpec.configure do |config|
        config.before do
          File.write(File.join(ENV.fetch("PROCESS_RECORDS"), "\#{Process.pid}-\#{::PokaYokeMutation::Active.id}"), "")
        end
      end
    RUBY
  }.freeze
  private_constant(:REUSE, :PROJECTS, :RECORDING)

  Verified = Data.define(:statuses, :red_rabbits_by_process)
  private_constant(:Verified)

  def verified(runner, reuse, forks:)
    Dir.mktmpdir("pym-reuse-records-") do |records|
      flags = ["--max-test-runner-reuse", reuse.to_s, "--concurrency", "1", "--reporters", "json", "--andon", "50"]
      requires = (forks || !Process.respond_to?(:fork)) ? [] : [WITHOUT_FORK]
      outcome = run_in_copy(PROJECTS[runner], *flags, env: { PROCESS_RECORDS: records }, requires:) do |root|
        record_processes(root, runner)
      end

      assert_equal(0, outcome.status, outcome.err)
      Verified.new(statuses(outcome.report), red_rabbits_by_process(records))
    end
  end

  def record_processes(root, runner)
    helper, code = RECORDING[runner]
    File.open(File.join(root, helper), "a") { |file| file.write(code) }
  end

  def statuses(report)
    found = report["files"].flat_map do |file, entry|
      entry["mutants"].map { |red_rabbit| [file, red_rabbit["id"], red_rabbit["status"]] }
    end
    found.sort!
  end

  # The red rabbits that each process ran its poka-yokes with, by process. The
  # green rabbit test's records name no red rabbit.
  def red_rabbits_by_process(records)
    pairs = Dir.children(records).map { |name| name.split("-", 2) }
    pairs.reject! { |_process, id| id.empty? }
    pairs.group_by(&:first).transform_values { |found| found.to_h(&:reverse).keys }
  end

  def assert_reused(runner, forks:)
    reusing = verified(runner, REUSE, forks:)
    alone = verified(runner, 1, forks:)
    most = reusing.red_rabbits_by_process.values.map(&:size).max

    assert_equal(
      [alone.statuses, REUSE, 1],
      [reusing.statuses, most, alone.red_rabbits_by_process.values.map(&:size).max],
      reusing.red_rabbits_by_process.inspect
    )
  end

  def test_minitest_tests_give_each_red_rabbit_the_same_status_with_processes_that_each_run_more_than_one
    assert_reused(:minitest, forks: true)
  end

  def test_rspec_specs_give_each_red_rabbit_the_same_status_with_processes_that_each_run_more_than_one
    assert_reused(:rspec, forks: true)
  end

  # Where the system has fork, Ruby answers as it does on Windows for these.
  def test_minitest_tests_give_each_red_rabbit_the_same_status_with_processes_that_start_ahead_and_run_more_than_one
    assert_reused(:minitest, forks: false)
  end

  def test_rspec_specs_give_each_red_rabbit_the_same_status_with_processes_that_start_ahead_and_run_more_than_one
    assert_reused(:rspec, forks: false)
  end
end
