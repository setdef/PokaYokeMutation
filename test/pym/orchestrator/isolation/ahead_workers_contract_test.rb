# frozen_string_literal: true

require_relative("../../../support/testing")
require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")
require "etc"

module PokaYokeMutation
  # The isolation contract, against the adapter that starts each worker ahead of
  # its first red rabbit test, as it runs the runtime red rabbits through the
  # poka-yokes where Ruby has no fork, with workers that each run red rabbit
  # tests in turn with no limit, on every system. A worker that runs many red
  # rabbit tests carries one test's state into the next, as ADR 0015 accepts, so
  # the contract's check that a run leaves the next run unchanged isn't among
  # these.
  class AheadWorkersContractTest < Minitest::Test
    include Testing::IsolationContract::Statuses
    include Testing::IsolationContract::Crashes
    include Testing::IsolationContract::Pulses
    include Testing::IsolationContract::Cleanup

    parallelize_me!

    def isolation_under_test(cache, root, pulse)
      limits = Orchestrator::Isolation::WorkerLimits.new(Etc.nprocessors, 0)
      UnbundledIsolations.ahead(cache, root, pulse, limits:)
    end

    def runs_static_red_rabbits?
      false
    end

    # A worker loaded the project before any red rabbit was active, so a switch
    # in a constant's value has run already, whichever red rabbit test of the
    # worker's makes the red rabbit active.
    def test_a_red_rabbit_made_active_after_the_files_loaded_misses_their_load_time_code
      result = isolated_one(Testing::IsolationContract::SampleLibrary::STATIC, :loaded_value)

      assert_equal("FalselyAccepted", result.status)
    end
  end
end
