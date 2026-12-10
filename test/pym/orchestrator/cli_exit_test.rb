# frozen_string_literal: true

require_relative("../../support/cli_project")
require "pym/orchestrator/isolation/green_rabbit_test_error"
require "pym/orchestrator/language_constructs/source_code/unparsable"
require "pym/orchestrator/project_output/output_file/write_error"
require "pym/shared_kernel/language_constructs/unknown_syntax_error"
require "pym/shared_kernel/protocol/run_messages/poka_yokes_load_error"

module PokaYokeMutation
  # Checks the exit status of `pym verify` for each way a run ends, apart from the score, which
  # CLIExitAndonTest checks.
  class CLIExitTest < Minitest::Test
    PokaYokesLoadError = SharedKernel::Protocol::RunMessages::PokaYokesLoadError
    SourceCode = Orchestrator::LanguageConstructs::SourceCode
    private_constant(:PokaYokesLoadError, :SourceCode)

    parallelize_me!

    include CLIProject

    def test_an_interrupt_exits_as_a_shell_reports_ctrl_c
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: Interrupt))

      assert_equal([130, "Stopped by INT.\n"], [outcome.status, outcome.err])
    end

    def test_a_terminate_signal_exits_as_a_shell_reports_it
      assert_equal(143, pym("verify", pipeline: RecordingPipeline.new(raises: SignalException.new("TERM"))).status)
    end

    def test_a_green_rabbit_test_that_fails_exits_with_status_two_and_its_message_alone
      failure = Orchestrator::Isolation::GreenRabbitTestError.new("The dry run failed: ShopTest#test_total failed.")
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: failure))

      assert_equal([2, "The dry run failed: ShopTest#test_total failed.\n"], [outcome.status, outcome.err])
    end

    def test_poka_yokes_that_fail_to_load_exit_with_status_two_and_their_message_alone
      message = "The project's tests failed to load, so no mutant can run.\nNameError: Minitest"
      failure = PokaYokesLoadError.new(message)
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: failure))

      assert_equal([2, "#{message}\n"], [outcome.status, outcome.err])
    end

    def test_a_file_that_does_not_parse_exits_with_status_two_and_its_message_alone
      message = "pym can't parse lib/a.rb as Ruby 4.0.0: unexpected end-of-input, on line 2."
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: SourceCode::Unparsable.new(message)))

      assert_equal([2, "#{message}\n"], [outcome.status, outcome.err])
    end

    def test_a_prism_that_does_not_know_the_rubys_syntax_exits_with_status_two_and_its_message_alone
      message = "pym parses your files with Prism 2.1.0, which can't parse the syntax of Ruby 4.2.0. " \
        "Run your poka-yokes on Ruby 3.3 to 4.1, " \
        "or install a release of pym whose Prism parses the syntax of Ruby 4.2.0."
      failure = SharedKernel::LanguageConstructs::UnknownSyntaxError.new(message)
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: failure))

      assert_equal([2, "#{message}\n"], [outcome.status, outcome.err])
    end

    def test_a_report_that_cannot_be_written_exits_with_status_two_and_its_message_alone
      message = "The json reporter couldn't write reports/mutation/mutation.json: Permission denied."
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: Orchestrator::ProjectOutput::OutputFile::WriteError.new(message)))

      assert_equal([2, "#{message}\n"], [outcome.status, outcome.err])
    end

    def test_an_unexpected_error_exits_with_status_two_with_a_backtrace
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: RuntimeError.new("boom")))

      assert_equal(2, outcome.status)
      assert_match(/stopped because of a bug: RuntimeError: boom\n.*\n/m, outcome.err)
    end

    def test_an_unexpected_error_says_to_report_it_on_the_forum
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: RuntimeError.new("boom")))

      assert_includes(outcome.err, "Report it on the forum at https://forum.setdef.com/c/pym/16\n")
    end

    def test_an_unexpected_error_says_what_to_include_in_the_report
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: RuntimeError.new("boom")))

      assert_includes(outcome.err, "Include the command you ran, what it printed, your Ruby version,")
      assert_includes(outcome.err, "your operating system, and the backtrace above.")
    end

    PROBE = "\e]0;pwned\a\e[2J"
    SHOWN = '\e]0;pwned\a\e[2J'
    private_constant(:PROBE, :SHOWN)

    def stopped_by(error)
      outcome = pym("verify", pipeline: RecordingPipeline.new(raises: error))
      [outcome.status, outcome.err]
    end

    def test_a_failed_green_rabbit_test_shows_the_projects_control_characters_as_escapes_and_keeps_the_line_breaks
      failure = Orchestrator::Isolation::GreenRabbitTestError.new("The dry run failed.\r\nFailure:\n#{PROBE}\n")

      assert_equal([2, "The dry run failed.\r\nFailure:\n#{SHOWN}\n"], stopped_by(failure))
    end

    def test_poka_yokes_that_fail_to_load_show_each_control_character_of_the_project_as_an_escape
      failure = PokaYokesLoadError.new("The tests failed to load.\nRuntimeError: #{PROBE}")

      assert_equal([2, "The tests failed to load.\nRuntimeError: #{SHOWN}\n"], stopped_by(failure))
    end

    def test_a_file_that_does_not_parse_shows_each_control_character_of_its_source_as_an_escape
      failure = SourceCode::Unparsable.new("lib/a.rb doesn't parse: can't find string \"#{PROBE}\".")

      assert_equal([2, "lib/a.rb doesn't parse: can't find string \"#{SHOWN}\".\n"], stopped_by(failure))
    end

    def test_the_report_of_a_bug_shows_each_control_character_of_the_project_as_an_escape
      error = RuntimeError.new("The parent wrote #{PROBE}")
      error.set_backtrace(["/project/#{PROBE}.rb:1:in 'Kernel#require'"])
      shown = stopped_by(error).last

      assert_includes(shown, "RuntimeError: The parent wrote #{SHOWN}\n/project/#{SHOWN}.rb:1:in 'Kernel#require'\n")
      refute_match(/[\e\a]/, shown)
    end
  end
end
