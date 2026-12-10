# frozen_string_literal: true

require_relative("../../../support/green_rabbit_test_case")
require_relative("../../../support/unbundled_isolations")
require "pym/orchestrator/isolation/fresh_processes"

module PokaYokeMutation
  # The green rabbit test through the fresh-process adapter, in a fresh process
  # that loads the project, on every system.
  class FreshGreenRabbitTestTest < Minitest::Test
    include GreenRabbitTestCase

    parallelize_me!

    def green_rabbit_test_isolation(cache, root)
      UnbundledIsolations.fresh(cache, root)
    end

    def test_the_green_rabbit_test_and_a_red_rabbit_test_each_load_the_project
      assert_equal([["Rejected"], 2], green_rabbit_test_and_red_rabbit_test)
    end

    # The green rabbit test is the first process to load the project's
    # poka-yokes, so what they raise while they load is what a fork parent would
    # say of them.
    def test_poka_yokes_that_raise_while_they_load_fail_the_green_rabbit_test_as_they_fail_the_fork_parent
      error = assert_raises(SharedKernel::Protocol::RunMessages::PokaYokesLoadError) { green_rabbit_test("  raise(KeyError, \"locale\")") }

      assert_includes(
        error.message,
        "failed to load, so pym can't run red rabbits through them. Loading them raised:\nKeyError: locale"
      )
    end

    def test_the_green_rabbit_test_needs_starting_first
      config = Orchestrator::Configure::Config.new(scope: [], test_runner: "minitest")
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { Orchestrator::Isolation::FreshProcesses.new(@cache, @root).green_rabbit_test(config) }

      assert_includes(error.message, "call start first")
    end
  end
end
