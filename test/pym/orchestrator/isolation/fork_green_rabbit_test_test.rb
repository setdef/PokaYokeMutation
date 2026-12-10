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
    UnbundledIsolations.runtime(cache, root, forks: FORKS)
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
end
