# frozen_string_literal: true

require "stringio"
require_relative("../../test_helper")
require "pym/orchestrator/cli"
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks the command's words, streams, and exit statuses in this process.
  class CLITest < Minitest::Test
    parallelize_me!

    def test_version_prints_the_version_and_exits_with_status_zero
      status, out, err = run_cli("--version")

      assert_equal([0, "#{PokaYokeMutation::VERSION}\n", ""], [status, out, err])
    end

    def test_version_after_run_prints_the_version_and_exits_with_status_zero
      status, out, err = run_cli("verify", "--version")

      assert_equal([0, "#{PokaYokeMutation::VERSION}\n", ""], [status, out, err])
    end

    def test_version_after_run_runs_nothing_whatever_else_the_words_say
      status, out, err = run_cli("verify", "--andon", "20", "--version", "stryker.config.json")

      assert_equal([0, "#{PokaYokeMutation::VERSION}\n", ""], [status, out, err])
    end

    def test_help_in_each_spelling_prints_the_overview_to_standard_output
      [%w[help], %w[-h], %w[--help]].each do |argv|
        status, out, err = run_cli(*argv)

        assert_equal([0, Orchestrator::CLI::Usage::CommandFlags.overview, ""], [status, out, err], argv.inspect)
      end
    end

    def test_the_overview_sends_problems_to_the_forum
      status, out, = run_cli("help")

      assert_equal(0, status)
      assert_includes(out.split.join(" "), "Problems: https://forum.setdef.com/c/pym/16")
    end

    def test_the_overview_sends_readers_to_the_documentation_of_the_options
      status, out, = run_cli("help")

      assert_equal(0, status)
      assert_includes(
        out.split.join(" "),
        "Documentation: https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/README.md"
      )
    end

    def test_no_command_prints_the_overview_to_standard_error_and_exits_with_status_two
      status, out, err = run_cli

      assert_equal([2, "", Orchestrator::CLI::Usage::CommandFlags.overview], [status, out, err])
    end

    def test_an_unknown_command_names_itself_and_exits_with_status_two
      status, out, err = run_cli("frobnicate")

      assert_equal([2, ""], [status, out])
      assert_equal(%(Unknown command "frobnicate". Run "pym help" for the commands.\n), err)
    end

    def test_run_is_an_unknown_command_like_any_other
      status, out, err = run_cli("run")

      assert_equal([2, "", %(Unknown command "run". Run "pym help" for the commands.\n)], [status, out, err])
    end

    def test_a_misspelled_command_suggests_the_nearest
      _status, _out, err = run_cli("hlep")

      assert_includes(err, %(Did you mean "help"?))
    end

    def test_a_command_that_is_not_utf8_is_unknown_and_shows_its_bytes_as_text
      status, out, err = run_cli("x\xFF")

      assert_equal([2, ""], [status, out])
      assert_equal(%(Unknown command "x\\xFF". Run "pym help" for the commands.\n), err)
    end

    def test_a_help_topic_that_is_not_utf8_is_unknown_like_any_other_topic
      status, out, err = run_cli("help", "x\xFF")

      assert_equal([2, ""], [status, out])
      assert_equal(%(Unknown command "x\\xFF". Run "pym help" for the commands.\n), err)
    end

    private def run_cli(*argv)
      out = StringIO.new
      err = StringIO.new
      status = Orchestrator::CLI.call(argv, stdout: out, stderr: err)
      [status, out.string, err.string]
    end
  end
end
