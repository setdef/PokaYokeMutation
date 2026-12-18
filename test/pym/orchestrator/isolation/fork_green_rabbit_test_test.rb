# frozen_string_literal: true

require_relative("../../../support/green_rabbit_test_case")
require_relative("../../../support/unbundled_isolations")
require "pym/orchestrator/isolation/fork_per_run"

# The green rabbit test through the adapter that runs the system's runtime red
# rabbits through the poka-yokes: the adapter that forks, with a real fork
# parent and its child, where the system has fork, and the adapter that starts
# each red rabbit test's process ahead where it has none.
class ForkGreenRabbitTestTest < Minitest::Test
  include GreenRabbitTestCase

  parallelize_me!

  FORKS = Process.respond_to?(:fork)
  private_constant(:FORKS)

  def green_rabbit_test_isolation(cache, root)
    UnbundledIsolations.runtime(cache, root, forks: FORKS, reuse: @reuse || 1)
  end

  # Where the system has fork, the green rabbit test is a child of the parent
  # that forks each runtime red rabbit's test, so the project's poka-yokes load
  # once for both. Where it has none, each of them is a process that loads them.
  def test_the_green_rabbit_test_and_a_red_rabbit_test_load_the_project_in_each_process_that_runs_them
    assert_equal([["Rejected"], FORKS ? 1 : 2], green_rabbit_test_and_red_rabbit_test)
  end

  # Where the system has fork, a test that forks, as
  # ActiveSupport::Testing::Isolation forks for each test, reaches what its
  # child reaches. The child ends with exit!, as Rails' child does, and the
  # test waits for it. Where it has none, the test reaches it itself.
  def test_a_hit_in_a_child_that_a_poka_yoke_forks_lands_in_the_poka_yokes_bucket
    reach = FORKS ? "Process.wait(fork { Shop.total(10); exit!(0) })" : "Shop.total(10)"
    found = green_rabbit_test("  def test_total = #{reach}")

    assert_equal([2], found.buckets["ShopTest#test_total"])
  end

  # A worker that runs one red rabbit test ends with it, so the hit limit, and the green rabbit
  # test's counts that it comes from, are there only for workers that may run more. Red rabbit 1's
  # hit comes as the project loads, before any poka-yoke, and red rabbit 2's in the poka-yoke.
  def test_the_green_rabbit_test_counts_the_hits_in_its_poka_yokes_when_a_worker_may_run_more_than_one_red_rabbit_test
    counts = [1, 0].map do |reuse|
      @reuse = reuse
      green_rabbit_test("  def test_total = assert_equal(20, Shop.total(10))").hit_counts
    end

    assert_equal([{}, { 2 => 1 }], counts)
  end
end
