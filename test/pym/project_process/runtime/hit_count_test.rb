# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime/hit_count"

module PokaYokeMutation
  # How the count of the active red rabbit's runs reaches its hit limit, with a stand-in for
  # Process whose ID a test can change, as a fork changes it.
  class HitCountTest < Minitest::Test
    parallelize_me!

    # A process whose ID is +pid+.
    Pid = Struct.new(:pid)
    private_constant(:Pid)

    def count(process = Pid.new(10))
      ProjectProcess::Runtime::HitCount.new(process).tap(&:restart)
    end

    def test_runs_up_to_the_limit_pass
      hit_count = count
      3.times { hit_count.ran(3) }

      assert_equal([3, false], [hit_count.count, hit_count.reached?(3)])
    end

    def test_the_run_past_the_limit_raises
      hit_count = count
      3.times { hit_count.ran(3) }
      error = assert_raises(ProjectProcess::Runtime::HitCount::Reached) { hit_count.ran(3) }

      assert_equal("The red rabbit's code ran more than 3 times, its hit limit.", error.message)
      assert(hit_count.reached?(3))
    end

    def test_a_forked_process_counts_on_and_never_raises
      process = Pid.new(10)
      hit_count = count(process)
      process.pid = 11
      5.times { hit_count.ran(3) }

      assert_equal([5, true], [hit_count.count, hit_count.reached?(3)])
    end

    def test_a_restart_counts_from_zero
      hit_count = count
      5.times { hit_count.ran(9) }
      hit_count.restart

      assert_equal(0, hit_count.count)
    end
  end
end
