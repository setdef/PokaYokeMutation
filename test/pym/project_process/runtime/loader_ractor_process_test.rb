# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/loader_project")
require_relative("../../../support/projects_ruby")

# Checks the loader's hook for a load in a Ractor other than the main one, in
# processes of their own, which run the projects' Ruby: Ruby 4.0 runs the hook
# in that Ractor, and Ruby 4.1 in the main one.
class LoaderRactorProcessTest < Minitest::Test
  include LoaderProject

  parallelize_me!

  # The file prints what it holds, because the constants that it would set in
  # another Ractor are out of the program's reach.
  NOTE = <<~RUBY
    Ractor.new($LOAD_PATH.first + "/note.rb") { |note| load(note) }.join
  RUBY
  private_constant(:NOTE)

  def programs_ruby
    ProjectsRuby.gems.ruby
  end

  def run_installed(program)
    lib, cache = project(FILES, INSTRUMENTED)
    run_program("#{installed(lib, cache)}#{program}").first
  end

  def test_a_file_loaded_in_another_ractor_runs_its_instrumented_source
    assert_equal("instrumented\n", run_installed(NOTE))
  end

  def test_a_file_required_in_another_ractor_runs_its_instrumented_source
    assert_equal(":instrumented\nchecked\n", run_installed("Ractor.new { require 'line' }.join\np LINE\n#{CHECK}"))
  end
end
