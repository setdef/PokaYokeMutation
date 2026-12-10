# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")

module PokaYokeMutation
  # Checks how the command builds the status line that shows what a stage is
  # doing: it is on standard error and only on a terminal, it paints and measures
  # its text by the rules of the progress reporter, and the log level leaves it in.
  #
  # This class runs serially because ShippedPipeline's Verification stand-in keeps what it was
  # given in instance variables of its class, which every test shares.
  class VerifyAssemblerStatusTest < Minitest::Test
    include ShippedPipeline

    STATUS = "Making red rabbits from 312 files..."
    private_constant(:STATUS)

    # Stands in for a terminal that says how wide it is, which is 12 columns.
    class NarrowTerminal < Terminal
      def winsize
        [24, 12]
      end
    end

    def shown(stderr = Terminal.new, color: Orchestrator::CLI::Terminal::Color.new(true), **)
      run_with(reporters: [], stderr:, color:, **)
      ShippedPipeline::Verification.log.working(STATUS) { stderr.string.dup }
    end

    def test_the_status_is_shown_in_place_on_standard_error_when_it_is_a_terminal
      assert_equal("\r#{STATUS}\e[K", shown)
    end

    def test_nothing_is_written_for_the_status_when_standard_error_is_not_a_terminal
      assert_empty(shown(StringIO.new))
    end

    def test_the_status_is_painted_only_when_the_color_rules_allow_it
      painted = [false, true].map do |off|
        shown(color: Orchestrator::CLI::Terminal::Color.new(off)).include?("\e[36m")
      end

      assert_equal([true, false], painted)
    end

    def test_the_status_is_as_wide_as_the_terminal_says_it_is
      assert_equal("\rMaking red r\e[K", shown(NarrowTerminal.new))
    end

    def test_the_log_level_does_not_hide_the_status
      assert_equal("\r#{STATUS}\e[K", shown(log_level: "off"))
    end

    def test_the_output_takes_away_the_status_that_the_log_shows
      terminal = Terminal.new
      output = Orchestrator::CLI::Terminal::Output.of(terminal)
      run_with(reporters: [], stderr: output, color: Orchestrator::CLI::Terminal::Color.new(true))
      ShippedPipeline::Verification.log.show_status(STATUS)
      shown = output.status_shown?
      output.hide_status

      assert_equal([true, "\r#{STATUS}\e[K\r\e[K"], [shown, terminal.string])
    end

    def test_the_warning_that_comes_while_the_status_is_shown_goes_on_a_new_line
      stderr = Terminal.new
      run_with(reporters: [], stderr:, color: Orchestrator::CLI::Terminal::Color.new(true))
      written = ShippedPipeline::Verification.log.working(STATUS) do
        ShippedPipeline::Verification.log.warn("lib/a.rb:1: warning: ...")
        stderr.string.dup
      end

      assert_equal("\r#{STATUS}\e[K\r\e[Klib/a.rb:1: warning: ...\n\r#{STATUS}\e[K", written)
    end
  end
end
