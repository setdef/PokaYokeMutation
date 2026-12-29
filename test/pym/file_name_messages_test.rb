# frozen_string_literal: true

require_relative("../support/cli_project")
require_relative("../support/suites_ruby")
require_relative("../test_helper")
require "minitest/mock"
require "prism"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/sources"
require "pym/orchestrator/instrumentation"
require "pym/orchestrator/language_constructs/error_simulator/constructs/regex"
require "pym/orchestrator/language_constructs/error_simulator/permits/directives"
require "pym/orchestrator/language_constructs/error_simulator/policy"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require "pym/orchestrator/language_constructs/instrumenter/error"
require "pym/orchestrator/language_constructs/source_code/unparsable"
require "pym/orchestrator/log"
require "pym/project_process/runtime"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"

module PokaYokeMutation
  # Checks that every message that holds a file's name spells it with
  # SharedKernel::Generic::ProjectPaths::FileName.shown, so that no message holds a byte that isn't valid UTF-8, and a
  # name that holds a newline or a backslash can't pass for another name.
  #
  # This class runs serially because its tests replace `File.file?` and `File.read`, which every thread shares.
  class FileNameMessagesTest < Minitest::Test
    Configure = Orchestrator::Configure
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    Instrumentation = Orchestrator::Instrumentation
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    Log = Orchestrator::Log
    SourceCode = Orchestrator::LanguageConstructs::SourceCode
    private_constant(:Configure, :ErrorSimulator, :Instrumentation, :Instrumenter, :Log, :SourceCode)

    include CLIProject

    # A name with a byte that isn't UTF-8, a newline, and a backslash.
    BROKEN = "lib/caf\xE9\n\\x.rb".b
    SHOWN = 'lib/caf\xE9\x0A\\\\x.rb'
    private_constant(:BROKEN, :SHOWN)

    def test_the_warning_for_an_unknown_directive_gives_the_file_as_shown
      warnings = StringIO.new
      result = Prism.parse("# pym permit next-line Nope\nx = 1\n")
      ErrorSimulator::Permits::Directives.new(file: BROKEN, result:, names: ["Nines"], log: Log.new(warnings))

      assert_operator(warnings.string, :start_with?, "#{SHOWN}:1: warning: ")
      assert_predicate(warnings.string, :valid_encoding?)
    end

    def test_the_warning_for_a_regular_expression_that_cannot_be_read_gives_the_file_as_shown
      warnings = StringIO.new
      policy = ErrorSimulator::Policy.new(log: Log.new(warnings))
      result = Prism.parse("Regexp.new(\"(\")\n")
      parsed = ErrorSimulator::ParsedFile.of(BROKEN, result)
      ErrorSimulator::Walk.new(parsed, simulated_errors: [ErrorSimulator::Constructs::Regex], policy:).red_rabbits

      assert_operator(warnings.string, :start_with?, "#{SHOWN}:1: warning: ")
    end

    def test_the_error_for_a_file_that_does_not_parse_gives_the_file_as_shown
      error = SourceCode::Unparsable.unparsable(BROKEN, Prism.parse("def").errors.first, "4.0.2")

      assert_operator(error.message, :start_with?, "pym can't parse #{SHOWN} as Ruby ")
      assert_predicate(error.message, :valid_encoding?)
    end

    def test_the_error_for_a_template_gives_the_file_as_shown
      config = Configure::Config.new(scope: ["lib/**/*"], test_runner: "minitest", reporters: %w[clear-text])
      template = "#{BROKEN.delete_suffix('.rb')}.erb".b
      project = SharedKernel::Verification::Project.new(root: "/app", ruby: SuitesRuby::RUBY)
      templates = Instrumentation::TemplateRefusal.new
      instrumentation = Instrumentation.new(project, config, log: Log.new(StringIO.new), templates:)
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { instrumentation.call([template]) }

      assert_includes(error.message, "and #{SHOWN.delete_suffix('.rb')}.erb is in scope.\n")
    end

    def test_the_error_of_a_parse_worker_gives_the_file_of_the_red_rabbit_as_shown
      red_rabbit = Struct.new(:id, :file).new(7, BROKEN)
      message = Instrumenter::Error.parse_worker([red_rabbit], nil, "").message

      assert_includes(message, "red rabbit 7, from #{SHOWN}.")
      assert_predicate(message, :valid_encoding?)
    end

    def test_the_error_of_the_loading_check_lists_each_file_as_shown
      message = ProjectProcess::Runtime::Loader::Error.new([BROKEN], nil).message

      assert_equal("  #{SHOWN}", message.lines.last)
      assert_predicate(message, :valid_encoding?)
    end

    def test_the_error_for_a_configuration_file_that_does_not_exist_gives_the_file_as_shown
      error = assert_raises(Configure::Error) { Configure::Sources.locate(Dir.tmpdir, BROKEN) }

      assert_equal("The configuration file #{SHOWN} doesn't exist.", error.message)
    end

    def test_the_error_for_a_configuration_file_in_another_format_gives_the_file_as_shown
      error = File.stub(:file?, true) do
        assert_raises(Configure::Error) { Configure::Sources.locate(Dir.tmpdir, "#{BROKEN}.toml".b) }
      end

      assert_equal("#{SHOWN}.toml isn't a KDL file. Name a file whose name ends in .kdl.", error.message)
    end

    def test_the_error_for_a_configuration_file_in_json_or_yaml_gives_the_file_as_shown
      error = File.stub(:file?, true) do
        assert_raises(Configure::Error) { Configure::Sources.locate(Dir.tmpdir, "#{BROKEN}.yml".b) }
      end

      assert_includes(error.message, "so it doesn't read #{SHOWN}.yml.")
    end

    def test_the_errors_of_a_configuration_file_give_the_file_as_shown
      name = "#{BROKEN}.kdl".b
      located = File.stub(:file?, true) { Configure::Sources.locate(Dir.tmpdir, name) }
      error = File.stub(:file?, true) do
        File.stub(:read, "andon {") { assert_raises(Configure::Error) { located.source.read } }
      end

      assert_equal(
        ["#{SHOWN}.kdl", "#{SHOWN}.kdl isn't valid KDL"],
        [located.label, error.message[/\A.*?isn't valid KDL/]]
      )
    end

    def test_the_error_for_a_configuration_file_with_a_nul_byte_gives_the_file_as_shown
      outcome = pym("verify", "--config-file", "a\0b\xE9.kdl")

      assert_equal([2, %(The configuration file "a\\x00b\\xE9.kdl" has a NUL byte.\n)], [outcome.status, outcome.err])
    end
  end
end
