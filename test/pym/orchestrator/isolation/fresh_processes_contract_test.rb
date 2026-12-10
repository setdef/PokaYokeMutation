# frozen_string_literal: true

require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")
require "pym/orchestrator/isolation/fresh_processes"
require_relative("../../../support/testing")

module PokaYokeMutation
  # The isolation contract, against the adapter that runs each run in a fresh
  # process, on every system.
  class FreshProcessesContractTest < Minitest::Test
    include Testing::IsolationContract

    parallelize_me!

    def isolation_under_test(cache, root, pulse)
      UnbundledIsolations.fresh(cache, root, pulse)
    end

    def runs_static_red_rabbits?
      true
    end

    # The red rabbit is active before the process starts, so the switch in a
    # constant's value takes the red rabbit's branch while its file loads.
    def test_a_static_red_rabbit_is_active_while_its_file_loads
      result = isolated_one(Testing::IsolationContract::SampleLibrary::STATIC, :loaded_value)

      assert_equal("Rejected", result.status)
    end
  end
end
