# frozen_string_literal: true

require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")
require "pym/orchestrator/isolation/fork_per_run"
require_relative("../../../support/testing")

module PokaYokeMutation
  # The isolation contract, against the adapter that runs the runtime red
  # rabbits through the poka-yokes where the system has fork, which forks a
  # child for each red rabbit test from a parent that loaded the poka-yokes, and
  # against the adapter that starts the process of each red rabbit test ahead of
  # it where the system has none.
  class ForkPerRunContractTest < Minitest::Test
    include Testing::IsolationContract

    parallelize_me!

    def isolation_under_test(cache, root, pulse)
      UnbundledIsolations.runtime(cache, root, pulse)
    end

    def runs_static_red_rabbits?
      false
    end

    # Each child's code loaded in the parent before any red rabbit was active,
    # and so did each process started ahead, so a switch in a constant's value
    # has run already. This is why a static red rabbit's test needs a fresh
    # process.
    def test_a_red_rabbit_made_active_after_the_files_loaded_misses_their_load_time_code
      result = isolated_one(Testing::IsolationContract::SampleLibrary::STATIC, :loaded_value)

      assert_equal("FalselyAccepted", result.status)
    end
  end
end
