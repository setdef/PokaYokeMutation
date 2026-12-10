# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")
require "json"
require "tmpdir"

# Runs `pym verify` as a user runs it, with three red rabbit tests at once, on
# a project whose one poka-yoke writes down the PYM_WORKER that it reads and
# when it ran. Each red rabbit runs through that poka-yoke, and so does the
# green rabbit, so the records show every process that ran the project's
# poka-yokes, on the path that forks, where the system has fork, and on the
# path with no fork.
class EndToEndWorkerTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  PROJECT = "worker_project"
  CONCURRENCY = 3
  FLAGS = ["--concurrency", CONCURRENCY.to_s].freeze
  private_constant(:PROJECT, :CONCURRENCY, :FLAGS)

  # One run's record: the number it read, and when its test started and
  # ended, in seconds.
  Record = Data.define(:worker, :started, :ended) do
    def at_once_with?(other)
      started < other.ended && other.started < ended
    end

    def whole_below?(bound)
      worker.to_s.match?(/\A\d+\z/) && Integer(worker, 10) < bound
    end
  end
  private_constant(:Record)

  def records(requires: [])
    Dir.mktmpdir("pym-workers-") do |folder|
      outcome = run_in_copy(PROJECT, *FLAGS, env: { WORKER_RECORDS: folder }, requires:)

      assert_equal(0, outcome.status, outcome.err)
      Dir.glob("*.json", base: folder).map { |name| Record.new(*JSON.parse(File.read(File.join(folder, name)))) }
    end
  end

  # The pairs of records whose tests ran at the same moment.
  def at_once(records)
    records.combination(2).select { |one, other| one.at_once_with?(other) }
  end

  # Whether each record holds a whole number below +below+, the earliest
  # holds 0, no two records at the same moment hold the same number, and
  # some records were at the same moment, so the check had runs to compare.
  def assert_workers(records, below)
    pairs = at_once(records)
    shared = pairs.select { |one, other| one.worker == other.worker }
    whole = records.all? { |record| record.whole_below?(below) }

    assert_equal([true, "0", [], true], [whole, records.min_by(&:started).worker, shared, pairs.any?], records.inspect)
  end

  # The green rabbit test runs first and alone, so the earliest record is its own.
  # Where the system has no fork, as on Windows, the numbers reach as far as
  # in the next test.
  def test_each_run_reads_a_number_that_no_run_at_the_same_moment_reads_and_the_green_rabbit_tests_is_zero
    assert_workers(records, Process.respond_to?(:fork) ? CONCURRENCY : 2 * CONCURRENCY)
  end

  # A process that starts ahead of its run holds its number while it loads,
  # so the numbers reach past the concurrency, though never past twice it.
  def test_where_ruby_has_no_fork_each_fresh_process_reads_a_number_of_its_own_too
    assert_workers(records(requires: Process.respond_to?(:fork) ? [WITHOUT_FORK] : []), 2 * CONCURRENCY)
  end
end
