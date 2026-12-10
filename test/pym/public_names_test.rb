# frozen_string_literal: true

require_relative("../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../fixtures/pym_paths")
require_relative("../support/isolation_stand_ins")
require_relative("../support/process_files")
require_relative("../support/runtime_process")
require "pym/launcher/ruby_fiddle"
require "pym/orchestrator/isolation/command"
require "pym/orchestrator/language_constructs/instrumenter/parsing/worker_command"
require "pym/orchestrator/reporters/live_log/recipe"
require "pym/shared_kernel/generic/processes/process_group"
require "pym/shared_kernel/language_constructs/syntax"
require "tmpdir"

module PokaYokeMutation
  # Which of the gem's names code outside the gem can reach in each kind of
  # process that the gem starts: `PokaYokeMutation`,
  # `PokaYokeMutation::VERSION`, `PokaYokeMutation::Active`, and
  # `PokaYokeMutation.main`, and no other. Each test starts a process that
  # loads the process's first file of the gem, as the process does, and then
  # every other file of the gem that the process can load, so that the code
  # of every command, mode, and system is in it, whichever order the process
  # loads it in.
  class PublicNamesTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    include IsolationStandIns
    include RuntimeProcess

    Syntax = SharedKernel::LanguageConstructs::Syntax
    private_constant(:Syntax)

    parallelize_me!

    FILES = ProcessFiles.new(PymPaths::LIB)
    APP = File.expand_path("../../packaging/app/main.rb", __dir__)
    # Each process prints the names that code outside the gem can reach and
    # that aren't public.
    PROGRAM = <<~RUBY
      File.readlines("first", chomp: true).each { |path| require(path) }
      File.readlines("later", chomp: true).each { |path| require(path) }
      p([PokaYokeMutation.constants - %i[VERSION Active], PokaYokeMutation.singleton_methods - %i[main]])
    RUBY
    private_constant(:FILES, :APP, :PROGRAM)

    # The gem's files that a process loads first, and the rest that it can
    # load, are written to files in its folder, because a command line of
    # every path is too long for Windows. The folder has no Gemfile, so that a
    # project process sets up no bundle.
    def stray_names(first)
      later = first.flat_map { |path| FILES.reachable(path) } - first
      Dir.mktmpdir("pym-names-") do |root|
        { first:, later: }.each { |name, paths| File.write(File.join(root, name.to_s), paths.join("\n")) }
        # The orchestrator's code on Windows loads the Fiddle that Ruby
        # installed, which the suite's bundle doesn't hold.
        fiddle = { RUBYLIB: Launcher::RubyFiddle.require_paths.join(File::PATH_SEPARATOR) }
        run_program(PROGRAM, fiddle, gems: %w[prism], folder: root)
      end
    end

    # The path of the file that a command loads with -r.
    def required(command)
      path = command[command.index("-r") + 1]
      path.end_with?(".rb") ? path : "#{path}.rb"
    end

    def test_the_executable_leaves_only_the_public_names_reachable
      assert_equal(["[[], []]\n", []], stray_names(FILES.named_by(PymPaths::EXE)))
    end

    def test_the_packaged_app_leaves_only_the_public_names_reachable
      assert_equal(["[[], []]\n", []], stray_names(FILES.named_by(APP)))
    end

    def test_a_project_process_leaves_only_the_public_names_reachable
      first = required(Orchestrator::Isolation::Command.for(RbConfig.ruby))

      assert_equal(["[[], []]\n", []], stray_names([first]))
    end

    def test_a_parse_worker_leaves_only_the_public_names_reachable
      command = Instrumenter::Parsing::WorkerCommand.build(Syntax.new(ruby_version: RUBY_VERSION))

      assert_equal(["[[], []]\n", []], stray_names([required(command)]))
    end

    def test_the_sweep_of_a_process_group_leaves_only_the_public_names_reachable
      process = FakeProcess.new
      SharedKernel::Generic::Processes::ProcessGroup::Swept.keep({}, process)
      _environment, *command, _options = process.keeper_spawns.first

      assert_equal(["[[], []]\n", []], stray_names([required(command)]))
    end

    def test_the_server_of_the_live_log_report_leaves_only_the_public_names_reachable
      command = Orchestrator::Reporters::LiveLog::Recipe::SERVER.words.call("page.html")

      assert_equal(["[[], []]\n", []], stray_names([required(command)]))
    end
  end
end
