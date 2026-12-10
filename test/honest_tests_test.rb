# frozen_string_literal: true

require_relative "support/throwaway_tests"
require_relative "test_helper"
require "pathname"

# Whether the suite fails a test that takes arguments, and a test that makes no
# assertion, judges only the tests of its own folder, whatever path Ruby loaded
# them by, and leaves a test that skips or fails as it is.
class HonestTestsTest < Minitest::Test
  parallelize_me!

  # Collects what a run records, as the reporter of a suite does.
  class Recorded
    attr_reader :results

    def initialize
      @results = []
    end

    def prerecord(*); end

    def record(result)
      @results << result
    end
  end
  private_constant(:Recorded)

  def test_a_test_that_takes_arguments_fails
    failures = failures_of { define_method(:test_helper) { |*files| assert(files) } }

    assert_match(/test_helper takes arguments/, failures.join)
  end

  def test_a_test_that_makes_no_assertion_fails
    failures = failures_of { define_method(:test_nothing) { nil } }

    assert_match(/test_nothing made no assertion/, failures.join)
  end

  def test_a_test_that_makes_an_assertion_passes
    assert_empty(failures_of { define_method(:test_something) { assert_predicate(1, :positive?) } })
  end

  def test_a_test_of_this_folder_is_judged_by_an_absolute_path
    assert(HonestTests.judged?(File.join(__dir__, "nothing_test.rb")))
  end

  def test_a_test_of_this_folder_is_judged_by_a_relative_path
    assert(HonestTests.judged?(Pathname(__dir__).relative_path_from(Pathname(Dir.pwd)).join("nothing_test.rb").to_s))
  end

  def test_a_test_of_another_folder_is_not_judged
    refute(HonestTests.judged?(File.join(File.dirname(__dir__), "nothing_test.rb")))
  end

  def test_a_test_with_no_file_is_not_judged
    refute(HonestTests.judged?(nil))
  end

  def test_a_test_that_skips_is_left_skipped
    results = results_of { define_method(:test_later) { skip("later") } }

    assert_equal([[Minitest::Skip]], failure_classes(results))
  end

  def test_a_test_that_raises_gets_no_second_failure
    results = results_of { define_method(:test_wrong) { raise(ArgumentError, "wrong") } }

    assert_equal([[Minitest::UnexpectedError]], failure_classes(results))
  end

  private def failures_of(&)
    results_of(&).flat_map { |result| result.failures.map(&:message) }
  end

  private def failure_classes(results)
    results.map { |result| result.failures.map(&:class) }
  end

  private def results_of(&)
    tests = ThrowawayTests.class_of(&)
    recorded = Recorded.new
    tests.runnable_methods.each { |name| Minitest::Runnable.run(tests, name, recorded) }
    recorded.results
  end
end
