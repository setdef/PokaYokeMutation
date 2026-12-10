# frozen_string_literal: true

require_relative("../../../support/child_processes")
require_relative("../../../support/isolation_stand_ins")
require_relative("../../../support/throwaway_tests")

# That a test of the isolation code leaves no process running, whichever way
# it ends.
class IsolationStandInsTest < Minitest::Test
  parallelize_me!

  include ChildProcesses

  def leaking_tests(&ending)
    ThrowawayTests.class_of do
      include(IsolationStandIns)

      attr_reader(:pid)

      define_method(:test_it) do
        @pid = scripted("sleep").first
        instance_exec(&ending)
      end
    end
  end

  def started_by_a_test(&)
    leaking_tests(&).new("test_it").tap(&:run).pid
  end

  def test_a_process_ends_when_the_poka_yoke_that_started_it_passes
    refute(running?(started_by_a_test { nil }))
  end

  def test_a_process_ends_when_the_poka_yoke_that_started_it_fails
    refute(running?(started_by_a_test { flunk }))
  end

  def test_a_process_ends_when_the_poka_yoke_that_started_it_raises
    refute(running?(started_by_a_test { raise(ArgumentError, "boom") }))
  end
end
