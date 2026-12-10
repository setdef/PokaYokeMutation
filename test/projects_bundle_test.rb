# frozen_string_literal: true

require_relative "test_helper"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../tasks/projects_bundle"

# tasks/projects_bundle.rb: the projects' Ruby installs the bundle with its own
# Bundler, and its folder comes first on PATH, where a program that names
# `ruby`, as `#!/usr/bin/env ruby` does, finds that Ruby.
class ProjectsBundleTest < Minitest::Test
  parallelize_me!

  RUBY = File.join("projects", "bin", "ruby")
  FOLDER = File.join("projects", "bin")
  private_constant(:RUBY, :FOLDER)

  def path_of(*folders)
    folders.join(File::PATH_SEPARATOR)
  end

  def test_the_projects_ruby_runs_the_bundle_program_beside_it
    expected = [RUBY, File.join("projects", "bin", "bundle"), "install", "--quiet"]

    assert_equal(expected, ProjectsBundle.command(RUBY))
  end

  def test_the_projects_rubys_folder_comes_first_on_path
    environment = { PATH: path_of("suite", "bin"), HOME: "home" }.transform_keys(&:to_s)
    expected = { PATH: path_of(FOLDER, "suite", "bin") }.transform_keys(&:to_s)

    assert_equal(expected, ProjectsBundle.path(RUBY, environment))
  end

  def test_the_variable_keeps_the_spelling_of_the_environments_name
    expected = { Path: path_of(FOLDER, "suite") }.transform_keys(&:to_s)

    assert_equal(expected, ProjectsBundle.path(RUBY, { Path: "suite" }.transform_keys(&:to_s)))
  end

  def test_with_no_path_the_projects_rubys_folder_is_the_whole_path
    assert_equal({ PATH: FOLDER }.transform_keys(&:to_s), ProjectsBundle.path(RUBY, {}))
  end
end
