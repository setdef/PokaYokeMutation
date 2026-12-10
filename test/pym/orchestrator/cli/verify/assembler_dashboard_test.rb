# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "pym/orchestrator/cleanup/left_folders"
require "pym/orchestrator/reporters/dashboard/report"
require "pym/shared_kernel/protocol/dashboard_api_key_variable"

module PokaYokeMutation
  # Checks what the command does for the dashboard reporter: it builds the
  # reporter when the option names it, and it reads the API key and leaves the
  # environment as it is, for every run.
  #
  # This class runs serially because ShippedPipeline's Verification stand-in keeps what it was
  # given in instance variables of its class, which every test shares.
  class VerifyAssemblerDashboardTest < Minitest::Test
    include ShippedPipeline

    def test_the_dashboard_reporter_is_built_when_the_option_names_it
      run_with(reporters: %w[dashboard])

      assert_equal([Orchestrator::Reporters::Dashboard::Report, Orchestrator::Cleanup::LeftFolders], ShippedPipeline::Verification.built.last.map(&:class))
    end

    def test_the_environment_is_left_as_it_is_whatever_the_reporters_are
      [%w[dashboard], []].each do |reporters|
        @environment = { SharedKernel::Protocol::DashboardApiKeyVariable::NAME => "0b0d9f0c-secret" }
        run_with(reporters:)

        assert_equal({ SharedKernel::Protocol::DashboardApiKeyVariable::NAME => "0b0d9f0c-secret" }, @environment)
      end
    end
  end
end
