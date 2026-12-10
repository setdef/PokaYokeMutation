# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/failures/output_closed"
require "pym/orchestrator/isolation/green_rabbit_test_error"
require "pym/orchestrator/language_constructs/source_code/unparsable"
require "pym/orchestrator/reporters/ink"
require "pym/orchestrator/status_line"
require "stringio"

module PokaYokeMutation
  # Checks the status that a run shows while its stages work, on a stand-in for a
  # terminal that keeps what is written, so it runs on every system.
  class VerificationStatusTest < Minitest::Test
    SourceCode = Orchestrator::LanguageConstructs::SourceCode
    private_constant(:SourceCode)

    parallelize_me!

    include PipelineRun
    include SampleValues

    MAKING = "\rMaking red rabbits from 1 file...\e[K"
    GREEN_RABBIT_TEST = "\rRunning your unchanged code through your poka-yokes (the green rabbit test)...\e[K"
    HIDDEN = "\r\e[K"
    PASSED = "In the green rabbit test, 1 poka-yoke accepted your unchanged code in 0 seconds: 0 ms inside " \
      "the poka-yoke and 1 ms outside it, which pym adds to each red rabbit's time limit.\n"
    private_constant(:MAKING, :GREEN_RABBIT_TEST, :HIDDEN, :PASSED)

    def run_on_a_terminal(isolations, level: "info", **)
      terminal = StringIO.new
      status = Orchestrator::StatusLine.new(terminal, 80, Orchestrator::Reporters::Ink.new(enabled: false))
      log = Orchestrator::Log.new(terminal, level, status:)
      verification(isolations, log:).call(config(**))
      terminal.string
    ensure
      @written = terminal&.string
    end

    def test_a_run_names_each_stage_and_hides_the_last_before_the_line_that_says_the_green_rabbit_test_passed
      assert_equal("#{MAKING}#{GREEN_RABBIT_TEST}#{HIDDEN}#{PASSED}", run_on_a_terminal(Isolations.new(found:)))
    end

    def test_a_level_that_leaves_out_the_line_for_the_green_rabbit_test_does_not_leave_the_status_in
      assert_equal("#{MAKING}#{GREEN_RABBIT_TEST}#{HIDDEN}", run_on_a_terminal(Isolations.new(found:), level: "off"))
    end

    def test_a_green_rabbit_test_that_found_no_poka_yoke_hides_the_status_too
      isolations = Isolations.new(found: found_no_test)

      assert_includes(run_on_a_terminal(isolations, allow_empty: true), "#{GREEN_RABBIT_TEST}#{HIDDEN}")
    end

    def test_a_green_rabbit_test_that_failed_hides_the_status_before_the_error_goes_out
      isolations = Isolations.new(
        found:,
        green_rabbit_test_raises: Orchestrator::Isolation::GreenRabbitTestError.new("A test failed.")
      )
      assert_raises(Orchestrator::Isolation::GreenRabbitTestError) { run_on_a_terminal(isolations) }

      assert_equal("#{MAKING}#{GREEN_RABBIT_TEST}#{HIDDEN}", @written)
    end

    def test_an_error_while_the_red_rabbits_are_made_hides_the_status_too
      File.write(File.join(@root, "lib/broken.rb"), "def\n")
      assert_raises(SourceCode::Unparsable) { run_on_a_terminal(Isolations.new(found:)) }

      assert_equal("\rMaking red rabbits from 2 files...\e[K#{HIDDEN}", @written)
    end

    def test_an_error_between_the_stages_hides_the_status_too
      assert_raises(Errno::ENOSPC) { run_on_a_terminal(Isolations.new(found:, open_raises: Errno::ENOSPC)) }
      assert_equal("#{MAKING}#{HIDDEN}", @written)
    end

    # Stands in for a terminal whose reader goes away once the first line is
    # taken away.
    class Gone
      def initialize
        @hidden = 0
      end

      def show(_text)
        nil
      end

      def hide
        @hidden += 1
        raise(Orchestrator::Failures::OutputClosed, "The reader has gone.") if @hidden > 1
      end

      def beside
        yield
      end
    end

    def test_the_error_that_stopped_the_run_is_the_one_that_leaves_when_the_status_cannot_be_hidden
      log = Orchestrator::Log.new(StringIO.new, status: Gone.new)
      isolations = Isolations.new(
        found:,
        green_rabbit_test_raises: Orchestrator::Isolation::GreenRabbitTestError.new("A test failed.")
      )
      pipeline = verification(isolations, log:)

      error = assert_raises(Orchestrator::Isolation::GreenRabbitTestError) { pipeline.call(config) }

      assert_equal("A test failed.", error.message)
    end
  end
end
