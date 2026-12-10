# frozen_string_literal: true

require_relative("../../../support/rspec_project")
require "minitest/mock"

module PokaYokeMutation
  # How the RSpec adapter turns what RSpec found when it ran an example into
  # the test's result, with small projects loaded into this process. Each
  # project's groups have descriptions of their own, because every group stays
  # defined here.
  #
  # This class runs serially because its tests replace `Process.clock_gettime`, which every thread shares, and its tests
  # load test projects into this process, where their classes and the test framework's settings stay for every thread.
  class RSpecResultsTest < Minitest::Test
    include RSpecProject

    BROKEN_CONTEXT = { "spec/broken_context_spec.rb": <<~RUBY }.freeze
      RSpec.describe "BrokenContext" do
        before(:context) { raise("Raised in before(:context).") }
        it("never runs") { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:never) }
      end
    RUBY
    PENDING = { "spec/pending_spec.rb": <<~RUBY }.freeze
      RSpec.describe "Pending" do
        it("fails as expected") do
          pending("It isn't built.")
          raise("Not built.")
        end

        it("is marked to skip", skip: "Later.") { raise("Never runs.") }
      end
    RUBY
    LEAVING = { "spec/leaving_spec.rb": "RSpec.describe('Leaving') { it('exits') { exit } }\n" }.freeze
    TIMED = { "spec/timed_spec.rb": "RSpec.describe('Timed') { it('takes time') { nil } }\n" }.freeze
    private_constant(:BROKEN_CONTEXT, :LEAVING, :PENDING, :TIMED)

    def test_an_error_in_a_before_context_hook_fails_the_example_without_running_it
      runner = loaded(BROKEN_CONTEXT)
      Testing::SampleRuns.take
      result = run_named(runner, "BrokenContext never runs").first

      assert_equal("failed", result.status)
      assert_includes(result.failure_message, "Raised in before(:context).")
      assert_empty(Testing::SampleRuns.take)
    end

    def test_a_pending_example_and_one_marked_to_skip_are_skipped
      results = run_named(loaded(PENDING), "Pending fails as expected", "Pending is marked to skip")

      assert_equal([["skipped", nil]] * 2, results.map { |result| [result.status, result.failure_message] })
    end

    def test_an_example_that_exits_leaves_the_run_after_the_observer_heard_it_start
      runner = loaded(LEAVING)
      observer = Testing::Observer.new
      id = id_of(runner, "Leaving exits")
      Testing::SampleRuns.take

      assert_raises(SystemExit) { runner.run([id], bail: false, observer:) }
      assert_equal([[:started, id, 0]], observer.events)
    end

    def test_the_time_runs_on_the_monotonic_clock_in_milliseconds_from_when_the_example_starts
      runner = loaded(TIMED)
      id = id_of(runner, "Timed takes time")
      # When the adapter makes the result, when the example starts, and when
      # it finishes.
      times = [1000.0, 1100.0, 1350.5]
      clock = Process.method(:clock_gettime)
      stand_in = lambda do |kind, *unit|
        (unit == [:float_millisecond] && kind == Process::CLOCK_MONOTONIC) ? times.shift : clock.call(kind, *unit)
      end
      result = Process.stub(:clock_gettime, stand_in) { run_ids(runner, id).first }

      assert_in_delta(250.5, result.duration_ms)
    end
  end
end
