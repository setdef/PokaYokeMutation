# frozen_string_literal: true

require_relative("../../../../support/dashboard_requests")
require "pym/orchestrator/reporters/dashboard/wire"

module PokaYokeMutation
  # Checks that a request ends at the time limit that the wire is built with,
  # against a dashboard that never answers.
  class DashboardWireTest < Minitest::Test
    parallelize_me!

    include DashboardRequests

    def test_a_request_that_passes_its_time_limit_ends_there
      address = URI(url("stall"))
      error = assert_raises(Orchestrator::Reporters::Dashboard::Failure) do
        Orchestrator::Reporters::Dashboard::Wire.new(0.3).call(address, Net::HTTP::Put.new(address))
      end

      assert_equal("The dashboard didn't finish answering PUT #{address} within 0.3 seconds.", error.message)
    end
  end
end
