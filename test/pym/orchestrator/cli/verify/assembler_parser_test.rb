# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "prism"

module PokaYokeMutation
  # Which parser the command names to the pipeline: the Prism that pym
  # parses with, whose version the evidence of an incremental verification
  # holds.
  #
  # This class runs serially because ShippedPipeline's Verification stand-in keeps what it was
  # given in instance variables of its class, which every test shares.
  class VerifyAssemblerParserTest < Minitest::Test
    include ShippedPipeline

    def test_the_pipeline_is_prepared_with_the_version_of_prism_that_pym_parses_with
      run_with(reporters: [])

      assert_equal("Prism #{Prism::VERSION}", ShippedPipeline::Verification.preparing.parser)
    end
  end
end
