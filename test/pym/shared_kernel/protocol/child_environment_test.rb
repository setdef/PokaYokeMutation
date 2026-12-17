# frozen_string_literal: true

require_relative("../../../fixtures/pym_paths")
require_relative("../../../support/locked_gems")
require_relative("../../../test_helper")
require "open3"
require "pym/orchestrator/language_constructs/instrumenter/parsing/worker_command"
require "pym/shared_kernel/protocol/child_environment"

module PokaYokeMutation
  # Checks the environment of each process that a run starts: it names the
  # dashboard's API key, the worker's slot, and the project's Ruby and `PATH` with no
  # value, which a spawn takes as unset. The test
  # that starts a process runs a parent that holds the key, and reads what its
  # child sees.
  class ChildEnvironmentTest < Minitest::Test
    parallelize_me!

    KEY = "STRYKER_DASHBOARD_API_KEY"
    # A process that holds the key and starts a child in the environment that the
    # parse worker's command gives, which says whether it holds the key.
    PARENT = <<~RUBY.freeze
      require "pym/orchestrator/language_constructs/instrumenter/parsing/worker_command"
      require "pym/shared_kernel/language_constructs/syntax"
      module PokaYokeMutation
        syntax = SharedKernel::LanguageConstructs::Syntax.new(ruby_version: RUBY_VERSION)
        environment = Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerCommand.build(syntax).first
        child = IO.popen([environment, *#{LeanRuby::COMMAND.inspect}, "-e", "print(ENV.key?('#{KEY}'))"], &:read)
        print(ENV.key?("#{KEY}"), " ", child)
      end
    RUBY
    private_constant(:KEY, :PARENT)

    def test_names_the_key_the_worker_and_the_launchers_ruby_and_path_with_no_value_beside_what_it_is_given
      given = { A: "1", B: nil }.transform_keys(&:to_s)
      ruby = SharedKernel::Verification::Project::Ruby
      names = [KEY, SharedKernel::Protocol::WorkerVariable::NAME]
      search_path = SharedKernel::Verification::Project::SearchPath
      unset = [*names, ruby::PATH_VARIABLE, ruby::VERSION_VARIABLE, search_path::VARIABLE].to_h { |name| [name, nil] }

      assert_equal(unset.merge(given), SharedKernel::Protocol::ChildEnvironment.with(given))
    end

    def test_a_parse_worker_starts_without_the_key_that_its_parent_has
      seen, = Open3.capture2(LockedGems.environment.merge(KEY => "secret"), *PymPaths::LEAN_RUBY, "-e", PARENT)

      assert_equal("true false", seen)
    end
  end
end
