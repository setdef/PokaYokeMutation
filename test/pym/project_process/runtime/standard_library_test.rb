# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/runtime_process")
require "tmpdir"

# Checks that the runtime, and the values that cross a pipe, load nothing
# outside the standard library: a process that loads the project's code
# resolves every gem against the project's bundle, so what it loads brings no
# gem of its own.
class StandardLibraryTest < Minitest::Test
  include RuntimeProcess

  parallelize_me!

  # What a project process loads: the runtime, every value that it writes,
  # reads, or holds one of, and the entry point of the isolation adapters,
  # with the code of each of its modes, which runs a red rabbit test there. A
  # value that crosses a pipe converts to JSON with the json that Ruby ships,
  # which a project's bundle can replace with any version, so none of them
  # loads another library.
  REQUIRES = <<~RUBY
    require "pym"
    require "pym/orchestrator/configure/config"
    require "pym/orchestrator/events"
    require "pym/shared_kernel/verification/green_rabbit_test_result"
    require "pym/project_process/ahead"
    require "pym/project_process/fork_parent"
    require "pym/project_process/fresh"
    require "pym/project_process"
    require "pym/shared_kernel/verification/location"
    require "pym/shared_kernel/verification/red_rabbit"
    require "pym/shared_kernel/verification/position"
    require "pym/orchestrator/red_rabbit_result"
    require "pym/shared_kernel/verification/red_rabbit_test"
    require "pym/project_process/runtime"
    require "pym/shared_kernel/verification/poka_yoke"
    require "pym/shared_kernel/verification/poka_yoke_result"
  RUBY
  private_constant(:REQUIRES)

  # Prints each file that the requires load from outside the gem's lib folder,
  # Ruby's own library folders, and the folders of the json that RubyGems
  # activates. json is a default gem, so a project's bundle can lock another
  # version, and the folder of that version is where its files load from.
  PROGRAM = <<~RUBY.freeze
    before = $LOADED_FEATURES.dup
    #{REQUIRES}    json = Gem.loaded_specs["json"]&.full_require_paths || []
    folders = [$LOAD_PATH.first, RbConfig::CONFIG["rubylibdir"], RbConfig::CONFIG["rubyarchdir"], *json]
    puts(($LOADED_FEATURES - before).reject { |path| folders.any? { |folder| path.start_with?("\#{folder}/") } })
  RUBY
  private_constant(:PROGRAM)

  # The process starts in the root of a project with no Gemfile, so that it sets
  # up no bundle: the repository's own Gemfile locks gems that a job on another
  # Gemfile hasn't installed.
  def run_in_project(program)
    Dir.mktmpdir("pym-project-") { |root| run_program(program, folder: root) }
  end

  def test_the_runtime_and_the_values_load_only_the_standard_library
    assert_equal(["", []], run_in_project(PROGRAM))
  end

  def test_the_runtime_and_the_values_load_neither_prism_refract_regexp_parser_zeitwerk_nor_erubi
    program = "#{REQUIRES}puts $LOADED_FEATURES.grep(/prism|refract|regexp_parser|zeitwerk|erubi/)"

    assert_equal(["", []], run_in_project(program))
  end

  # A project can define a constant that a library of Ruby's defines, such as
  # a class named Delegator, and a project process that loaded the library
  # first would make the project's own definition a reopening of Ruby's.
  def test_the_runtime_with_its_templates_defines_no_constant_that_a_project_could_define
    program = "#{REQUIRES}require \"pym/project_process/runtime/loader\"\nputs defined?(::Delegator).inspect"

    assert_equal(["nil\n", []], run_in_project(program))
  end

  def test_the_check_sees_a_gem_that_loads
    program = "require 'regexp_parser'\nputs $LOADED_FEATURES.grep(/prism|refract|regexp_parser|zeitwerk|erubi/).any?"

    assert_equal(["true\n", []], run_program(program))
  end
end
