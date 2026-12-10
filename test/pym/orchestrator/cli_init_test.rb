# frozen_string_literal: true

require_relative("../../support/kdl_files")
require "securerandom"
require_relative("../../support/cli_project")
require_relative("../../support/usage_spec")
require "pym/orchestrator/cli/usage/command_flags"
require "pym/orchestrator/configure"

module PokaYokeMutation
  # Checks `pym init` with no terminal: the file it writes, and what it
  # tells.
  class CLIInitTest < Minitest::Test
    parallelize_me!

    include CLIProject
    include ::KdlFiles

    FILE = ".config/pym/config.kdl"
    REPORTERS = %w[clear-text progress html].freeze
    EXIT_STATUSES = [
      "- 0: pym wrote the file, or showed the help or the version.",
      "- 2: pym didn't write the file: a configuration file exists; a value that pym verify would refuse;",
      "a project with both a test/ and a spec/ folder, or neither, and no --test-runner;",
      "a mistake on the command line; input that ended at a question; a file that can't be written; or a bug in pym.",
      "- 129: A HUP signal stopped pym init before it wrote the file.",
      "- 130: An INT signal, such as Ctrl-C at a question, stopped pym init before it wrote the file.",
      "- 141: Standard output or standard error closed before pym init finished.",
      "- 143: A TERM signal stopped pym init before it wrote the file.",
    ].freeze
    private_constant(:FILE, :REPORTERS, :EXIT_STATUSES)

    def test_a_project_with_a_test_folder_gets_a_file_for_minitest_and_the_default_reporters
      outcome = pym("init")

      assert_equal([0, ""], [outcome.status, outcome.err])
      written = options_of(outcome.files[FILE])

      assert_equal({ testRunner: "minitest", reporters: REPORTERS }, written)
    end

    def test_a_project_with_a_spec_folder_gets_a_file_for_rspec
      outcome = pym("init", files: { "spec/": nil, "test/": false })

      assert_equal([0, "rspec"], [outcome.status, options_of(outcome.files[FILE])[:testRunner]])
    end

    def test_the_file_is_kdl_with_an_option_on_each_line_and_a_line_break_at_the_end
      assert_equal(%(test-runner minitest\nreporters clear-text progress html\n), pym("init").files[FILE])
    end

    def test_a_list_with_nothing_in_it_is_written_as_the_option_alone
      assert_equal(%(test-runner minitest\nreporters\n), pym("init", "--reporters", "").files[FILE])
    end

    def test_it_writes_no_other_file
      outcome = pym("init", files: { "lib/a.rb": "A = 1" })

      assert_equal([FILE, "lib/a.rb"], outcome.files.keys.sort)
      assert_equal("A = 1", outcome.files["lib/a.rb"])
    end

    def test_it_says_what_it_wrote_and_that_pym_verify_reads_it
      assert_equal(
        %(Wrote .config/pym/config.kdl, with the test runner "minitest" and the reporters "clear-text", "progress", ) +
          %(and "html". Every other option has its default, and pym verify reads the file.\n),
        pym("init").out
      )
    end

    def test_pym_verify_reads_the_file_that_it_wrote
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "spec"))
        pipeline = RecordingPipeline.new
        statuses = %w[init verify].map do |command|
          Orchestrator::CLI.call([command], stdout: StringIO.new, stderr: StringIO.new, root:, pipeline:)
        end

        assert_equal([0, 0], statuses)
        assert_equal(["rspec", REPORTERS, %i[test_runner reporters]], reading(pipeline.config))
      end
    end

    def test_the_long_help_says_what_it_writes
      assert_includes(
        init_spec.help_long.split.join(" "),
        "Writes .config/pym/config.kdl in the current directory, with the test runner and the reporters, so that " \
          "every other option keeps its default."
      )
    end

    def test_help_lists_the_flags_that_write_text_and_run_nothing
      help = pym("init", "--help").out.split.join(" ")

      assert_includes(help, "-h, --help Shows how to use pym init on standard output, and exits with 0")
      assert_includes(help, "--version Shows the version of pym on standard output, and exits with 0.")
    end

    def test_help_says_where_each_default_comes_from
      runner = init_spec.flags.find { |flag| flag.name == "test-runner" }

      assert_includes(
        runner.help_long.split.join(" "),
        "the default is the test runner that pym verify chooses from the project's test/ or spec/ folder"
      )
      assert_includes(pym("init", "--help").out.split.join(" "), "(default: clear-text,progress,html)")
    end

    def test_help_lists_every_exit_status_that_init_can_end_with
      exits = pym("init", "--help").out.split.join(" ")[/Exit statuses:.*/]

      EXIT_STATUSES.each { |status| assert_includes(exits, status) }
    end

    def test_the_overview_lists_the_command
      assert_match(/^  init  +Write a configuration file for the project$/, pym("help").out)
    end

    def test_a_misspelled_command_suggests_init
      assert_includes(pym("ini").err, %(Did you mean "init"?))
    end

    def test_a_file_that_the_system_wont_let_it_write_is_a_write_error_that_names_it
      answers = Orchestrator::CLI::Init::Answers.new(test_runner: "minitest", reporters: REPORTERS)
      writer = Orchestrator::CLI::Init::ConfigWriter.new(File.join(Dir.tmpdir, "pym-init-#{SecureRandom.hex(8)}"))
      error = assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { writer.write(answers) }

      assert_operator(error.message, :start_with?, "The init command couldn't write #{FILE}: ")
      assert_operator(error.message, :end_with?, ". Fix the error, or write the file yourself.")
    end

    private def init_spec
      Ferro::UsageLib::Spec.parse_file(UsageSpec::PATH).cmd.subcommands["init"]
    end

    private def reading(config)
      [config.test_runner, config.reporters, config.given]
    end
  end
end
