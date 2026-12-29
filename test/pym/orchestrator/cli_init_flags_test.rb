# frozen_string_literal: true

require_relative("../../support/cli_project")
require_relative("../../support/kdl_files")
require_relative("../../support/suites_ruby")

module PokaYokeMutation
  # Checks the flags of `pym init`: that each takes the values that the
  # same option takes in `pym verify`, is checked as `pym verify` checks it,
  # and gives the message that `pym verify` gives.
  class CLIInitFlagsTest < Minitest::Test
    parallelize_me!

    include CLIProject
    include ::KdlFiles

    FILE = ".config/pym/config.kdl"
    BAD = "x\xFF"
    UNKNOWN_RUNNER = %(--test-runner is "cucumber", but pym takes only "minitest" or "rspec" for it.)
    UNKNOWN_REPORTER = %(pym has no reporter named "dots". ) +
      %(The reporters option takes "clear-text", "progress", "json", "html", and "dashboard".\n)
    private_constant(:FILE, :BAD, :UNKNOWN_RUNNER, :UNKNOWN_REPORTER)

    def test_test_runner_gives_the_test_runner_over_the_folder_that_the_project_has
      outcome = pym("init", "--test-runner", "rspec")

      assert_equal([0, "rspec"], [outcome.status, written(outcome)[:testRunner]])
    end

    def test_test_runner_makes_a_project_with_neither_folder_or_both_a_project_that_init_can_write_for
      outcomes = [{ "test/": false }, { "spec/": nil }].map do |files|
        pym("init", "--test-runner=minitest", files:)
      end

      assert_equal([[0, "minitest"]] * 2, outcomes.map { |outcome| [outcome.status, written(outcome)[:testRunner]] })
    end

    def test_reporters_gives_the_reporters_and_adds_up_over_repeats
      outcome = pym("init", "--reporters", "json,html", "--reporters", "dashboard")

      assert_equal(%w[json html dashboard], written(outcome)[:reporters])
    end

    def test_reporters_with_empty_text_gives_an_empty_list_as_it_does_for_pym_verify
      assert_empty(written(pym("init", "--reporters", ""))[:reporters])
    end

    def test_reporters_none_writes_an_empty_list_as_empty_text_does
      assert_equal(pym("init", "--reporters", "").files, pym("init", "--reporters", "none").files)
    end

    def test_reporters_with_empty_text_is_told_as_no_reporters
      assert_equal(
        %(Wrote .config/pym/config.kdl, with the test runner "minitest" and no reporters. ) +
          "Every other option has its default, and pym verify reads the file.\n",
        pym("init", "--reporters", "").out
      )
    end

    def test_the_file_has_only_the_options_that_a_flag_gave_and_the_two_it_always_writes
      assert_equal(%i[testRunner reporters], written(pym("init", "--reporters", "json")).keys)
    end

    def test_no_input_is_a_flag_that_changes_nothing_with_no_terminal
      assert_equal(pym("init").files, pym("init", "--no-input").files)
    end

    def test_a_test_runner_that_does_not_exist_is_refused_as_pym_verify_refuses_it_and_writes_nothing
      outcome = pym("init", "--test-runner", "cucumber")

      assert_equal(
        [2, %(#{UNKNOWN_RUNNER} Run "pym help init" for the flags.\n), {}],
        [outcome.status, outcome.err, outcome.files]
      )
      assert_equal(
        %(#{UNKNOWN_RUNNER} Run "pym help verify" for the flags.\n),
        shipped_run("--test-runner", "cucumber").last
      )
    end

    def test_a_reporter_that_does_not_exist_is_refused_as_pym_verify_refuses_it_and_writes_nothing
      outcome = pym("init", "--reporters", "clear-text,dots")

      assert_equal([2, UNKNOWN_REPORTER, {}], [outcome.status, outcome.err, outcome.files])
      assert_equal(UNKNOWN_REPORTER, shipped_run("--reporters", "clear-text,dots").last)
    end

    def test_a_value_that_is_not_utf8_is_refused_with_the_line_that_pym_verify_gives
      %w[--test-runner --reporters].each do |flag|
        outcome = pym("init", flag, BAD)
        line = pym("verify", flag, BAD).err.sub("pym help verify", "pym help init")

        assert_equal([2, line, {}], [outcome.status, outcome.err, outcome.files], flag)
      end
    end

    def test_a_flag_that_lacks_its_value_is_refused_as_it_is_for_pym_verify
      outcome = pym("init", "--test-runner")

      assert_equal(%(The flag --test-runner needs a value. Run "pym help init" for the flags.\n), outcome.err)
    end

    def test_a_project_with_neither_folder_or_both_and_no_flag_names_the_flag
      advice = " Pass --test-runner minitest or --test-runner rspec.\n"
      errors = [{ "test/": false }, { "spec/": nil }].map { |files| pym("init", files:).err }

      assert_equal([true, true], errors.map { |error| error.end_with?(" folder.#{advice}") })
    end

    def test_every_flag_is_in_the_help
      help = pym("help", "init").out.split.join(" ")

      assert_match(/--test-runner <NAME> The test runner .* \[possible values: minitest, rspec\]/, help)
      assert_includes(help, "--reporters <NAMES> The reporters that write the error-proofing verification log,")
      assert_includes(help, "--no-input Takes the default for each value that you don't give as a flag")
    end

    private def written(outcome)
      options_of(outcome.files[FILE])
    end

    # What the command that ships does with the flag, before it reads a file.
    private def shipped_run(*flags)
      err = StringIO.new
      status = Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "test"))
        settings = { stdout: StringIO.new, stderr: err, env: SuitesRuby::ENVIRONMENT, root: }
        Orchestrator::CLI.call(["verify", *flags], **settings)
      end
      [status, err.string]
    end
  end
end
