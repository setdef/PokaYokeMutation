# frozen_string_literal: true

require_relative("../../../../support/cli_project")
require_relative("../../../../support/usage_spec")
require "pym/orchestrator/cli/usage/command_flags"
require "pym/orchestrator/failures/bug_report"

module PokaYokeMutation
  # Checks the help that ferro-usage_lib renders from pym.usage.kdl, which
  # pym writes when the CLI reads its words from the spec: the overview of
  # the commands, and the page of each command.
  class UsageHelpTest < Minitest::Test
    CLI = Orchestrator::CLI
    Failures = Orchestrator::Failures
    private_constant(:CLI, :Failures)

    parallelize_me!

    include CLIProject

    SPEC = Concurrent::Delay.new { Ferro::UsageLib::Spec.parse_file(UsageSpec::PATH) }
    VERIFY_LONG_HELP = "Reads the configuration file and checks every option. Then pym makes red rabbits from the " \
      "files in scope, runs each red rabbit through your poka-yokes, and reports each one that your poka-yokes " \
      "missed. Each option of the configuration file has a flag of the same name, and a flag's value takes the " \
      "place of the option's value in the file. A flag that takes a list takes its values separated by commas, and " \
      "the flag again adds more. A flag that takes file patterns also takes each word after it, up to the next " \
      "flag, so a file that the shell put in a pattern's place is a pattern too. A switch takes =true or =false, " \
      "and its --no- form turns it off. In a list, pym refuses the word none, which only --andon takes, where the " \
      "file takes #null. A short flag takes its value as the next word, as in -c 4."
    SOCKET_WARNING = "Anyone who can reach the socket can connect to it and have pym run the project's poka-yokes: " \
      "any user of the computer for a loopback address such as localhost, and any computer that reaches the " \
      "address for another. Use stdio on a computer that other people share."
    DOCUMENTATION = "https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/README.md"
    private_constant(:SPEC, :VERIFY_LONG_HELP, :SOCKET_WARNING, :DOCUMENTATION)

    def page
      CLI::Usage::CommandFlags.overview
    end

    def test_help_in_each_spelling_writes_the_overview_of_the_spec_to_standard_output
      outcomes = [%w[help], %w[-h], %w[--help], %w[help help]].map { |argv| pym(*argv) }

      assert_equal([[0, page, ""]] * 4, outcomes.map { |outcome| [outcome.status, outcome.out, outcome.err] })
    end

    def test_no_command_writes_the_overview_to_standard_error_and_ends_with_status_two
      outcome = pym

      assert_equal([2, "", page], [outcome.status, outcome.out, outcome.err])
    end

    def test_the_overview_ends_with_where_the_documentation_is_where_to_report_a_problem_and_the_license
      # ferro-usage_lib wraps a long line of the help.
      words = pym("help").out.split

      assert_equal(
        ["Documentation:", DOCUMENTATION, "Problems:", Failures::BugReport::FORUM, "License:", "Apache-2.0"],
        words.last(6)
      )
    end

    def test_the_overview_lists_the_environment_variables_that_the_spec_declares
      rows = SPEC.value!.cmd.envs.map { |env| "- #{env.name}: #{env.help}" }

      assert_includes(pym("help").out.split.join(" "), ["Environment variables:", *rows].join(" "))
    end

    def test_each_page_lists_the_exit_statuses_that_its_command_declares_in_order
      root = SPEC.value!.cmd
      commands = root.subcommands
      pages = [[%w[help], root], [%w[verify --help], commands["verify"]], [%w[init -h], commands["init"]]]

      [*pages, [%w[serve --help], commands["serve"]]].each do |argv, command|
        assert_includes(pym(*argv).out.split.join(" "), exit_statuses(command), argv.inspect)
      end
    end

    def test_the_root_command_ends_with_the_statuses_that_the_spec_declares_for_it_and_no_others
      shown = [%w[help], %w[-h], %w[--help], %w[--version]].map { |argv| pym(*argv).status }
      refused = [[], %w[bogus], %w[--bogus]].map { |argv| pym(*argv).status }

      assert_equal([[0] * 4, [2] * 3], [shown, refused])
      assert_equal(SPEC.value!.exit_codes.to_set(&:code), (shown + refused).to_set)
    end

    def test_the_long_about_of_pym_says_what_a_red_rabbit_is_and_what_pym_does_with_it
      assert_equal(
        "pym verifies your poka-yokes, your automated tests. A red rabbit is your code with one known defect: pym " \
          "makes red rabbits from your code, runs each one through your poka-yokes, and reports each one that your " \
          "poka-yokes missed.",
        SPEC.value!.about_long.split.join(" ")
      )
    end

    def test_the_long_help_of_verify_says_how_its_flags_take_values
      # The spec wraps the text at 120 columns, so the words are compared.
      assert_equal(VERIFY_LONG_HELP, SPEC.value!.cmd.subcommands["verify"].help_long.split.join(" "))
    end

    def test_the_page_of_serve_lists_its_channels_and_no_help_command
      outcome = pym("serve", "--help")

      assert_equal([0, %w[socket stdio]], [outcome.status, outcome.out.scan(/^  (\w+)  /).flatten])
    end

    def test_help_after_a_channel_of_serve_is_the_page_of_the_channel
      pages = [%w[serve socket --help], %w[serve --port 0 socket -h], %w[serve stdio -h -- --bogus]].map do |argv|
        pym(*argv).then { |outcome| [outcome.status, outcome.out[/^Usage: .*$/]] }
      end

      channels = %w[socket socket stdio].map { |channel| [0, "Usage: pym serve #{channel} [-- VERIFY_FLAG]…"] }

      assert_equal(channels, pages)
    end

    def test_the_page_of_the_socket_says_who_can_reach_it_and_lists_the_exit_statuses_of_serve
      page = pym("serve", "socket", "--help").out.split.join(" ")

      assert_includes(page, SOCKET_WARNING)
      assert_includes(page, exit_statuses(SPEC.value!.cmd.subcommands["serve"]))
    end

    private def exit_statuses(command)
      rows = command.exit_codes.sort_by(&:code).map { |exit_code| "- #{exit_code.code}: #{exit_code.help}" }
      ["Exit statuses:", *rows].join(" ")
    end
  end
end
