# frozen_string_literal: true

require_relative("support/projects_ruby")
require_relative("test_helper")

# The environment in which the projects' Ruby reports the suite's bundle as
# it installed it. A spawn adds the variables it is given to those that the
# process inherits, so a variable that the suite's Bundler set, and that the
# environment from before it leaves out, reaches the projects' Ruby unless
# the environment unsets it.
class ProjectsRubyTest < Minitest::Test
  parallelize_me!

  def test_a_variable_that_the_suites_bundler_set_is_unset
    current = { BUNDLER_SETUP: "suite/bundler/setup", HOME: "home" }.transform_keys(&:to_s)
    original = { HOME: "home" }.transform_keys(&:to_s)
    environment = ProjectsRuby.outside_the_suites_bundle(current, original)

    unset = environment.key?("BUNDLER_SETUP")

    assert_equal([true, nil, "home"], [unset, *environment.values_at("BUNDLER_SETUP", "HOME")])
  end

  def test_the_projects_ruby_sets_up_the_suites_gemfile_with_its_own_gems
    environment = ProjectsRuby.outside_the_suites_bundle({ GEM_HOME: "suite" }.transform_keys(&:to_s), {})
    expected = [Bundler.default_gemfile.to_s, nil, nil, nil, nil]

    assert_equal(expected, environment.values_at("BUNDLE_GEMFILE", "RUBYOPT", "RUBYLIB", "GEM_HOME", "GEM_PATH"))
  end
end
