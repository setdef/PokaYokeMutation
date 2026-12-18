# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "minitest/mock"

module PokaYokeMutation
  # Which limit the command gives the workers that start ahead of their red
  # rabbit tests where the system has no fork: the configuration's, and one red
  # rabbit test each without it.
  #
  # This class runs serially because ShippedPipeline's Verification stand-in keeps what it was
  # given in instance variables of its class, which every test shares, and because its test
  # replaces `PokaYokeMutation::Orchestrator::CLI::Verify::Isolations.new`, which every thread
  # shares.
  class VerifyAssemblerReuseTest < Minitest::Test
    include ShippedPipeline

    def limit_given(**)
      given = nil
      record = -> (*, limits:, **) { given = limits }
      Orchestrator::CLI::Verify::Isolations.stub(:new, record) { run_with(forks: false, reporters: [], **) }
      given.reuse
    end

    def test_the_workers_that_start_ahead_get_the_limit_of_the_configuration
      limits = [limit_given, limit_given(max_test_runner_reuse: 3), limit_given(max_test_runner_reuse: 0)]

      assert_equal([1, 3, 0], limits)
    end
  end
end
