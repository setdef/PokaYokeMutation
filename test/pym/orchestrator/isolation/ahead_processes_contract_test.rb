# frozen_string_literal: true

require_relative("../../../support/testing")
require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")

module PokaYokeMutation
  # The isolation contract, against the adapter that runs each red rabbit test
  # in a fresh process and starts that process ahead of the red rabbit test, as
  # it runs the runtime red rabbits through the poka-yokes where Ruby has no
  # fork, on every system.
  class AheadProcessesContractTest < Minitest::Test
    include Testing::IsolationContract

    parallelize_me!

    def isolation_under_test(cache, root, pulse)
      UnbundledIsolations.ahead(cache, root, pulse)
    end

    def runs_static_red_rabbits?
      false
    end

    # The process loaded the project before its red rabbit test was released,
    # with no red rabbit active, so a switch in a constant's value has run
    # already, as it has in a forked child.
    def test_a_red_rabbit_made_active_after_the_files_loaded_misses_their_load_time_code
      result = isolated_one(Testing::IsolationContract::SampleLibrary::STATIC, :loaded_value)

      assert_equal("FalselyAccepted", result.status)
    end
  end
end
