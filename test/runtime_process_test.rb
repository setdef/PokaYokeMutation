# frozen_string_literal: true

require_relative("support/runtime_process")
require_relative("support/throwaway_tests")
require_relative("test_helper")

# Whether a test that runs a program with RuntimeProcess ends at its bound
# when the program runs on. Open3 waits for the program once its block ends,
# so a program that still runs then would hold the test, and the suite, past
# every bound. The test that runs the program is a class of its own, with a
# bound of a second, which the suite never runs.
class RuntimeProcessTest < Minitest::Test
  parallelize_me!

  def hanging
    ThrowawayTests.class_of do
      include(RuntimeProcess)
      prepend(TimeBound.new(1))

      # Ends by itself, long after the bound, so that a fault leaves nothing
      # running for good.
      define_method(:test_runs_a_program_past_the_bound) { run_program("sleep(90)") }
    end
  end

  def test_a_program_that_runs_past_the_bound_ends_with_its_test
    errors = hanging.new("test_runs_a_program_past_the_bound").run.failures.map(&:error)

    assert_equal(["The test ran past its bound of 1 seconds."], errors.map(&:message))
  end
end
