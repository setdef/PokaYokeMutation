# frozen_string_literal: true

require_relative("../../support/cli_project")
require_relative("../../support/usage_spec")
require "pym/orchestrator/cli/choices"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/origin"
require "pym/orchestrator/log"

module PokaYokeMutation
  # Checks the help that `pym help verify` and `pym verify --help` write: that
  # every option, reporter, flag, and exit status of the command is in it.
  class CLIHelpTest < Minitest::Test
    CLI = Orchestrator::CLI
    Configure = Orchestrator::Configure
    Log = Orchestrator::Log
    private_constant(:CLI, :Configure, :Log)

    parallelize_me!

    include CLIProject

    EXIT_STATUSES = [
      "- 0: pym finished the verification, and its miss rate is at or below --andon, or --andon is none, or the " \
        "miss rate is n/a, with 0 red rabbits detected or missed, or pym didn't find a poka-yoke in the green " \
        "rabbit test and you gave --allow-empty; or, with --green-rabbit-test-only, the miss rate isn't over --andon " \
        "so far, which isn't a pass; or pym showed the help or the version.",
      "- 1: pym finished the verification, and its miss rate, or with --green-rabbit-test-only its minimum miss " \
        "rate, is over --andon: pym pulled the andon cord.",
      "- 2: pym couldn't finish the verification:",
      "a mistake on the command line or in the configuration",
      "a bundle that can't be set up",
      "poka-yokes that failed to load",
      "a green rabbit test with a false alarm, past its time limit, or in which pym didn't find a poka-yoke",
      "or a bug in pym.",
      "- 129: A HUP signal stopped the verification.",
      "- 130: An INT signal, such as Ctrl-C, stopped the verification.",
      "- 141: Standard output or standard error closed before the verification finished.",
      "- 143: A TERM signal stopped the verification.",
    ].freeze
    SWITCHES = %w[green-rabbit-test-only ignore-static allow-empty incremental force open-report].freeze
    private_constant(:EXIT_STATUSES, :SWITCHES)

    def test_every_option_has_a_flag_in_the_help
      help = pym("verify", "--help").out

      Configure::Config::OPTIONS.each_key do |option|
        assert_includes(help, Configure::Origin.flags.spell(option), option)
      end
    end

    def test_help_anywhere_on_the_command_line_lists_the_flags_even_bundled_or_after_a_mistake
      lines = [%w[-hh], %w[-hv], %w[--scope x -hh], %w[--bogus -h], %w[--test-runner -h], %w[-h x]]

      [%w[help verify], *lines.map { |words| ["verify", *words] }].each do |argv|
        outcome = pym(*argv)

        assert_equal([0, ""], [outcome.status, outcome.err], argv.inspect)
        assert_includes(outcome.out, "Usage: pym verify [FLAGS]", argv.inspect)
        SWITCHES.each { |flag| assert_includes(outcome.out, "--#{flag} / --no-#{flag}", argv.inspect) }
      end
    end

    def test_help_says_that_pym_makes_and_ignores_the_red_rabbits_of_a_permitted_language_construct
      assert_includes(help, "--permit <NAMES> Language construct names whose red rabbits pym makes and ignores")
    end

    def test_the_spec_lists_every_reporter_that_reporters_takes
      reporters = UsageSpec.read.options.find { |option| option.name == "reporters" }

      assert_equal(CLI::Choices::REPORTER_NAMES, reporters.choices)
    end

    def test_help_lists_the_flags_that_write_text_and_run_nothing
      assert_includes(help, "-h, --help Shows how to use pym verify on standard output, and exits with 0")
      assert_includes(help, "--version Shows the version of pym on standard output, and exits with 0.")
    end

    def test_help_lists_every_exit_status_that_a_verification_can_end_with
      exits = help[/Exit statuses:.*/]

      EXIT_STATUSES.each { |status| assert_includes(exits, status) }
    end

    def test_the_overview_lists_the_environment_variables_that_a_verification_reads
      overview = pym("help").out.split.join(" ")

      assert_includes(overview, "- STRYKER_DASHBOARD_API_KEY: The API key with which the dashboard reporter sends")
      assert_includes(
        overview,
        "- NO_COLOR: When it has a value, pym writes without color, as it does when TERM is dumb"
      )
    end

    def test_help_lists_every_level_that_log_level_takes
      assert_includes(
        help,
        "--log-level <LEVEL> The lowest level of message that pym logs [possible values: #{Log::LEVELS.join(', ')}]"
      )
    end

    def test_help_says_that_incremental_reuses_stored_results_and_stores_new_ones
      assert_includes(
        help,
        "--incremental / --no-incremental Reuse the stored results that still hold, and store the new ones"
      )
    end

    def test_help_for_a_command_that_does_not_exist_is_an_unknown_command
      assert_equal(
        [2, %(Unknown command "bogus". Run "pym help" for the commands.\n)],
        pym("help", "bogus").then { |outcome| [outcome.status, outcome.err] }
      )
    end

    # The page of pym verify, with each run of spaces and line breaks as one
    # space, since ferro-usage_lib wraps it.
    private def help
      pym("verify", "--help").out.split.join(" ")
    end
  end
end
