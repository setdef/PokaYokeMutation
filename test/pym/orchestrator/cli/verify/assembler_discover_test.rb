# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "pym/orchestrator/cleanup/left_folders"

module PokaYokeMutation
  # Checks what `Orchestrator::CLI::Verify::Assembler` hands the pipeline when an editor asks
  # `pym serve` only for the red rabbits, with the Mutation Server Protocol's
  # `discover`.
  #
  # This class runs serially because its tests read what
  # `ShippedPipeline::Verification` records, which every thread shares.
  class VerifyAssemblerDiscoverTest < Minitest::Test
    CLI = Orchestrator::CLI
    Cleanup = Orchestrator::Cleanup
    private_constant(:CLI, :Cleanup)

    include ShippedPipeline

    def test_discover_hands_the_pipeline_the_target_and_only_the_left_folders_and_gives_what_it_found
      target = Object.new
      assembler = assembler_of_project
      found = assembler.served(CLI::Terminal::Output.of(StringIO.new)).discover(config(reporters: []), target)
      pipeline = ShippedPipeline::Verification

      assert_equal([:found, target, [Cleanup::LeftFolders]], [found, pipeline.target, pipeline.built.last.map(&:class)])
    end

    def test_its_log_writes_to_standard_error_without_color
      stderr = ShippedPipeline::Terminal.new
      assembler_of_project.served(CLI::Terminal::Output.of(stderr)).discover(config(reporters: []), nil)
      ShippedPipeline::Verification.log.warn("lib/a.rb:1: warning: ...")

      assert_equal("lib/a.rb:1: warning: ...\n", stderr.string)
    end

    def test_a_served_verification_hands_the_pipeline_the_reporters_and_runs_the_target
      target = Object.new
      assembler = assembler_of_project
      served = assembler.served(CLI::Terminal::Output.of(StringIO.new))
      miss_rate = served.verify(config(reporters: []), target, [:listener])
      pipeline = ShippedPipeline::Verification
      listener, left = pipeline.built.last

      assert_equal([75.0, target, :listener, Cleanup::LeftFolders], [miss_rate, pipeline.target, listener, left.class])
    end

    private def assembler_of_project
      CLI::Verify::Assembler.new(
        "/project",
        env: {},
        forks: true,
        pipeline: ShippedPipeline::Verification,
        find_ruby: -> (_search_path) { RUBY }
      )
    end
  end
end
