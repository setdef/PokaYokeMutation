# frozen_string_literal: true

require_relative("../../../support/rspec_project")

# What the RSpec adapter does with what a project sets for the whole suite,
# in a project process of its own: the suite's hooks, an error outside any
# example, a fail_fast, and rspec-retry. Each case changes RSpec's
# configuration for good, so each runs in a process of its own.
class RSpecSuiteTest < Minitest::Test
  include RSpecProject

  parallelize_me!

  SUITE_HOOKS = { "spec/suite_spec.rb": <<~RUBY }.freeze
    RSpec.configure do |config|
      config.before(:suite) { puts("before suite") }
      config.after(:suite) { puts("after suite") }
    end

    RSpec.describe("Suite") do
      it("fails") { raise("Failed.") }
      it("passes") { nil }
    end
  RUBY
  # Each event of the run of SUITE_HOOKS' two examples, as the program
  # prints it.
  AROUND = [
    "before suite",
    "started ./spec/suite_spec.rb[1:1]",
    "finished ./spec/suite_spec.rb[1:1] failed",
    "started ./spec/suite_spec.rb[1:2]",
    "finished ./spec/suite_spec.rb[1:2] passed",
    "after suite",
  ].freeze
  FAST = {
    ".rspec": "--fail-fast\n",
    "spec/fast_spec.rb": "RSpec.describe('Fast') { it('fails') { raise('Failed.') }\nit('passes') { nil } }\n",
  }.freeze
  BEFORE_SUITE = { "spec/before_suite_spec.rb": <<~RUBY }.freeze
    RSpec.configure { |config| config.before(:suite) { raise("Raised before the suite.") } }
    RSpec.describe("BeforeSuite") { it("never runs") { puts("ran") } }
  RUBY
  AFTER_CONTEXT = { "spec/after_context_spec.rb": <<~RUBY }.freeze
    RSpec.describe("AfterContext") do
      after(:context) { raise("Raised after the context.") }
      it("passes") { nil }
    end
  RUBY
  FLAKY = { "spec/flaky_spec.rb": <<~RUBY }.freeze
    require "rspec/retry"
    RSpec.configure { |config| config.default_retry_count = 2 }

    RSpec.describe("Flaky") do
      it("passes the second time") do
        $tries = ($tries || 0) + 1
        RECORDER.record([$tries])
        raise("Failed the first time.") if $tries == 1
      end
    end
  RUBY
  RETRIED = <<~RUBY
    require "pym/project_process/runtime/recorder"
    RECORDER = module PokaYokeMutation; ProjectProcess::Runtime::Recorder.new; end
    runner = module PokaYokeMutation; ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd); end
    result = runner.run(["./spec/flaky_spec.rb[1:1]"], bail: false, observer: RECORDER).first
    puts(result.status, RECORDER.poka_yokes.map { |poka_yoke, bucket| [poka_yoke.id, bucket.to_a].inspect })
  RUBY
  RAISED = "raised PokaYokeMutation::ProjectProcess::TestRunners::RSpecRunner::NonExampleFailure"
  private_constant(:AFTER_CONTEXT, :AROUND, :BEFORE_SUITE, :FAST, :FLAKY, :RAISED, :RETRIED, :SUITE_HOOKS)

  def test_the_suites_hooks_run_once_around_the_chosen_examples
    output, = run_chosen(minitest_project(SUITE_HOOKS), "./spec/suite_spec.rb[1:1]", "./spec/suite_spec.rb[1:2]")

    assert_equal(AROUND, output)
  end

  def test_a_fail_fast_that_the_project_sets_doesnt_stop_a_run_that_doesnt_bail
    output, = run_chosen(minitest_project(FAST), "./spec/fast_spec.rb[1:1]", "./spec/fast_spec.rb[1:2]")

    assert_equal(["./spec/fast_spec.rb[1:1] failed", "./spec/fast_spec.rb[1:2] passed"], heard_finish(output))
  end

  def test_a_before_suite_hook_that_raises_raises_before_any_example_starts
    output, errors = run_chosen(minitest_project(BEFORE_SUITE), "./spec/before_suite_spec.rb[1:1]")

    assert_equal([RAISED], output)
    assert_includes(errors, "Raised before the suite.")
  end

  def test_an_after_context_hook_that_raises_raises_after_its_example_finished
    output, errors = run_chosen(minitest_project(AFTER_CONTEXT), "./spec/after_context_spec.rb[1:1]")

    assert_equal(["./spec/after_context_spec.rb[1:1] passed"], heard_finish(output))
    assert_equal(RAISED, output.last)
    assert_includes(errors, "Raised after the context.")
  end

  def test_an_example_that_rspec_retry_runs_again_adds_to_the_bucket_it_already_has
    output, = run_in(minitest_project(FLAKY), RETRIED, gems: %w[rspec-core rspec-retry])

    assert_equal(["passed", '["./spec/flaky_spec.rb[1:1]", [1, 2]]'], output.lines(chomp: true))
  end

  def heard_finish(lines)
    lines.grep(/\Afinished /) { |line| line.delete_prefix("finished ") }
  end
end
