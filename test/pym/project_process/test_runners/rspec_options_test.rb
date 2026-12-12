# frozen_string_literal: true

require_relative("../../../support/rspec_project")

module PokaYokeMutation
  # The options that the RSpec adapter gives RSpec, the formatters it takes out
  # of them, and how it hears of an error that RSpec reported outside any
  # example, without loading a project. A test that reads RSpec's options
  # doesn't apply them, so the options this process's RSpec runs with stay as
  # they were.
  class RSpecOptionsTest < Minitest::Test
    parallelize_me!

    Options = ProjectProcess::TestRunners::RSpecRunner::Options
    Formatters = ProjectProcess::TestRunners::RSpecRunner::Formatters
    NonExampleFailure = ProjectProcess::TestRunners::RSpecRunner::NonExampleFailure
    FAILED_RUNNING = "RSpec reported an error outside any example while it ran the chosen examples, and wrote it " \
      "to standard error. The rspec command reports a failure for such an error, whatever the examples did, so " \
      "pym can't tell whether your poka-yokes accepted the code."
    private_constant(:Formatters, :NonExampleFailure, :Options, :FAILED_RUNNING)

    def setup
      super
      require("rspec/core")
    end

    def test_with_no_files_the_default_path_is_the_file_to_run
      assert_equal(["spec"], Options.read([]).options[:files_or_directories_to_run])
    end

    def test_the_default_path_that_the_arguments_set_is_the_file_to_run
      assert_equal(["checks"], Options.read(["--default-path", "checks"]).options[:files_or_directories_to_run])
    end

    def test_the_files_that_the_arguments_name_are_the_files_to_run
      assert_equal(["spec/models"], Options.read(["spec/models"]).options[:files_or_directories_to_run])
    end

    def test_the_files_that_are_given_are_the_files_to_run_and_the_pattern_adds_no_other
      settings = Options.read(["spec/models"], ["/shop/spec/a_spec.rb"]).options

      assert_equal(["/shop/spec/a_spec.rb"], settings[:files_or_directories_to_run])
      assert_match(/\A\*\*/, settings[:pattern])
    end

    def test_an_empty_list_of_files_leaves_no_file_to_run_and_not_the_default_path
      assert_empty(Options.read([], []).options[:files_or_directories_to_run])
    end

    def test_a_folder_among_the_files_is_a_load_error_that_names_it
      error = assert_raises(LoadError) { Options.read([], [__dir__]) }

      assert_equal("cannot load such file -- #{__dir__}", error.message)
    end

    def test_a_dry_run_is_turned_off
      assert_same(false, Options.read(["--dry-run"]).options[:dry_run])
    end

    def test_the_formatters_are_taken_out_of_the_options
      settings = Options.read(["--format", "progress", "--out", "rspec.txt"]).options
      Formatters.taken_from(settings)

      refute(settings.key?(:formatters))
    end

    def test_a_formatter_that_rspec_cant_find_raises_as_it_does_for_the_rspec_command
      formatters = Formatters.taken_from(Options.read(["--format", "nope", "--out", "rspec.txt"]).options)
      error = assert_raises(ArgumentError) { formatters.load }

      assert_match(/\AFormatter 'nope' unknown/, error.message)
    end

    def test_a_failure_outside_any_example_raises_once
      RSpec.world.non_example_failure = true
      error = assert_raises(NonExampleFailure) { NonExampleFailure.check(NonExampleFailure::RUNNING) }

      assert_equal(FAILED_RUNNING, error.message)
      assert_nil(NonExampleFailure.check(NonExampleFailure::RUNNING))
    ensure
      RSpec.world.non_example_failure = false
    end
  end
end
