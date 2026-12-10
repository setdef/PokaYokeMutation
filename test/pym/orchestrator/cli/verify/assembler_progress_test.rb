# frozen_string_literal: true

require_relative("../../../../support/progress_run")
require_relative("../../../../support/shipped_pipeline")

module PokaYokeMutation
  # Checks how the command builds the progress reporter: it writes to standard
  # error and never to standard output, it animates only on a terminal, and it
  # paints and measures the bar by the color rules and the width of the terminal.
  #
  # This class runs serially because ShippedPipeline's Verification stand-in keeps what it was
  # given in instance variables of its class, which every test shares.
  class VerifyAssemblerProgressTest < Minitest::Test
    include ShippedPipeline

    def test_the_progress_reporter_writes_to_standard_error_and_never_to_standard_output
      stdout = StringIO.new
      stderr = Terminal.new
      run_with(reporters: ["progress"], stdout:, stderr:)
      progress = ShippedPipeline::Verification.built.last.first
      [ProgressRun.plan, ProgressRun.red_rabbit_test_completed(1, "Rejected")].each { |event| progress.call(event) }

      assert_equal(["", 2], [stdout.string, stderr.string.scan("elapsed: <1m").size])
    end

    def test_the_progress_reporter_paints_only_when_the_color_rules_allow_it
      painted = [false, true].map do |off|
        stderr = Terminal.new
        run_with(reporters: ["progress"], stderr:, color: Orchestrator::CLI::Terminal::Color.new(off))
        ShippedPipeline::Verification.built.last.first.call(ProgressRun.plan)
        stderr.string.include?("\e[32m")
      end

      assert_equal([true, false], painted)
    end

    def test_the_progress_reporter_does_not_animate_when_standard_error_is_not_a_terminal
      stderr = StringIO.new
      run_with(reporters: ["progress"], stderr:)
      ShippedPipeline::Verification.built.last.first.call(ProgressRun.plan)

      assert_empty(stderr.string)
    end

    # Stands in for a terminal that says how wide it is.
    class WideTerminal < Terminal
      def winsize
        [24, 200]
      end
    end

    def bar_width(kind)
      stderr = kind.new
      run_with(reporters: ["progress"], stderr:, color: Orchestrator::CLI::Terminal::Color.new(true))
      ShippedPipeline::Verification.built.last.first.call(ProgressRun.plan)
      stderr.string[/\[( *)\]/, 1].length
    end

    def test_the_progress_bar_is_as_wide_as_the_terminal_says_it_is
      assert_equal([0, 50], [Terminal, WideTerminal].map { |kind| bar_width(kind) })
    end
  end
end
