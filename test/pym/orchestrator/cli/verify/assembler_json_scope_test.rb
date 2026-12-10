# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "minitest/mock"
require "pym/orchestrator/cli/verify/assembler"
require "pym/orchestrator/scope/files"
require "pym/shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  # Checks that the command refuses a file whose name isn't valid UTF-8 when a
  # reporter writes JSON, before it starts the pipeline.
  #
  # This class runs serially because its test replaces
  # `PokaYokeMutation::Orchestrator::Scope::Files.new`, which every thread shares.
  class VerifyAssemblerJsonScopeTest < Minitest::Test
    include ShippedPipeline

    def test_a_file_whose_name_is_not_utf8_stops_a_run_with_the_json_reporter_before_the_pipeline_starts
      ShippedPipeline::Verification.instance_variable_set(:@config, nil)
      files = Data.define(:to_a).new(["lib/caf\xE9.rb".b])
      error = Orchestrator::Scope::Files.stub(:new, files) { assert_raises(SharedKernel::Generic::UnsupportedError) { run_with(reporters: %w[json]) } }

      assert_equal([SharedKernel::Generic::UnsupportedError, nil], [error.class, ShippedPipeline::Verification.config])
    end
  end
end
