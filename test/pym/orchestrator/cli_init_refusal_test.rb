# frozen_string_literal: true

require_relative("../../support/cli_project")

# Checks what `pym init` refuses, and that a refusal writes nothing.
class CLIInitRefusalTest < Minitest::Test
  parallelize_me!

  include CLIProject

  KDL = ".config/pym/config.kdl"
  FILE = "stryker.config.json"
  YAML = "stryker.config.yml"
  CANNOT_CHOOSE = "pym can't tell which test runner to use, because the project has"
  ADVICE = "Pass --test-runner minitest or --test-runner rspec."
  EXISTS = "%<name>s already exists, so nothing was written. Delete it first.\n"
  private_constant(:KDL, :FILE, :YAML, :CANNOT_CHOOSE, :ADVICE, :EXISTS)

  def test_a_project_with_neither_folder_stops_with_status_two_and_writes_nothing
    outcome = pym("init", files: { "test/": false })

    assert_equal(
      [2, "", {}, "#{CANNOT_CHOOSE} neither a test/ nor a spec/ folder. #{ADVICE}\n"],
      [outcome.status, outcome.out, outcome.files, outcome.err]
    )
  end

  def test_a_project_with_both_folders_stops_with_status_two_and_writes_nothing
    outcome = pym("init", files: { "spec/": nil })

    assert_equal(
      [2, {}, "#{CANNOT_CHOOSE} both a test/ and a spec/ folder. #{ADVICE}\n"],
      [outcome.status, outcome.files, outcome.err]
    )
  end

  def test_a_kdl_file_that_exists_stops_with_status_two_and_stays_as_it_was
    outcome = pym("init", files: { KDL => "andon 50\n" })

    assert_equal(
      [2, "", { KDL => "andon 50\n" }, format(EXISTS, name: KDL)],
      [outcome.status, outcome.out, outcome.files, outcome.err]
    )
  end

  def test_a_json_or_yaml_file_beside_it_stays_as_it_was_and_does_not_stop_it
    files = { FILE => "{}", YAML => "reporters: []" }
    outcome = pym("init", files:)

    assert_equal([0, files], [outcome.status, outcome.files.slice(*files.keys)])
  end

  def test_a_file_that_exists_stops_it_before_it_chooses_a_test_runner
    outcome = pym("init", files: { KDL => "andon 50\n", :"test/" => false })

    assert_equal([2, format(EXISTS, name: KDL)], [outcome.status, outcome.err])
  end

  def test_a_word_that_is_not_a_flag_is_an_error_and_writes_nothing
    outcome = pym("init", "stryker.config.json")

    assert_equal(
      [2, {}, %(pym init doesn't take the word "stryker.config.json". Run "pym help init" for the flags.\n)],
      [outcome.status, outcome.files, outcome.err]
    )
  end

  def test_a_word_that_is_not_a_flag_is_shown_as_text
    assert_includes(pym("init", "x\xFF").err, %(pym init doesn't take the word "x\\xFF".))
  end

  def test_an_unknown_flag_is_an_error_that_points_to_the_help_and_writes_nothing
    outcome = pym("init", "--bogus")

    assert_equal(
      [2, {}, %(Unknown flag --bogus. Run "pym help init" for the flags.\n)],
      [outcome.status, outcome.files, outcome.err]
    )
  end

  def test_help_in_each_spelling_lists_the_command_and_writes_nothing
    [%w[init --help], %w[init -h], %w[help init], %w[init --bogus -h]].each do |argv|
      outcome = pym(*argv)

      assert_equal([0, "", {}], [outcome.status, outcome.err, outcome.files], argv.inspect)
      assert_includes(outcome.out, "Usage: pym init [FLAGS]", argv.inspect)
    end
  end

  def test_the_version_is_written_and_nothing_else_is_done
    outcome = pym("init", "--version")

    assert_equal([0, "#{PokaYokeMutation::VERSION}\n", {}], [outcome.status, outcome.out, outcome.files])
  end
end
