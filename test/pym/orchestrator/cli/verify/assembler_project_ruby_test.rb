# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "pym/shared_kernel/verification/project/search_path"
require "rbconfig"
require "stringio"

module PokaYokeMutation
  # Which Ruby the command hands the pipeline as the project's: the one that
  # runs the command, unless the command's environment names another or another
  # is given, and one Ruby for the whole run. And which `PATH` the project's
  # processes get: the one that the launcher handed over, if it did.
  #
  # This class runs serially because ShippedPipeline's Verification stand-in keeps what it was
  # given in instance variables of its class, which every test shares.
  class VerifyAssemblerProjectRubyTest < Minitest::Test
    include ShippedPipeline

    def test_the_pipeline_gets_the_project_with_the_ruby_that_the_command_is_given
      run_with(reporters: [])

      assert_equal(SharedKernel::Verification::Project.new(root: "/project", ruby: RUBY), ShippedPipeline::Verification.built.first)
    end

    def test_the_projects_ruby_is_the_one_that_runs_the_command_unless_another_is_given
      assembler = assembler_in("/project")
      assembler.call(config(reporters: []), streams_of(StringIO.new, StringIO.new), Orchestrator::CLI::Terminal::Color.new(false))

      assert_equal(SharedKernel::Verification::Project::Ruby.running, ShippedPipeline::Verification.built.first.ruby)
    end

    def test_the_projects_ruby_is_the_one_that_the_commands_environment_names
      env = { SharedKernel::Verification::Project::Ruby::PATH_VARIABLE => RbConfig.ruby, SharedKernel::Verification::Project::Ruby::VERSION_VARIABLE => RUBY.version }
      assembler = assembler_in("/project", env:)
      assembler.call(config(reporters: []), streams_of(StringIO.new, StringIO.new), Orchestrator::CLI::Terminal::Color.new(false))

      assert_equal(SharedKernel::Verification::Project::Ruby.new(path: RbConfig.ruby, version: RUBY.version), ShippedPipeline::Verification.built.first.ruby)
    end

    def test_the_projects_processes_get_the_path_that_the_commands_environment_hands_over
      env = { SharedKernel::Verification::Project::SearchPath::VARIABLE => "/usr/local/bin:/usr/bin" }
      assembler = assembler_in("/project", env:)
      assembler.call(config(reporters: []), streams_of(StringIO.new, StringIO.new), Orchestrator::CLI::Terminal::Color.new(false))

      assert_equal("/usr/local/bin:/usr/bin", ShippedPipeline::Verification.built.first.search_path)
    end
  end
end
