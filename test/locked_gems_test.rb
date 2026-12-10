# frozen_string_literal: true

require_relative("support/child_run")
require_relative("support/locked_gems")
require_relative("support/projects_ruby")
require_relative("support/unbundled_isolations")
require_relative("test_helper")
require "prism"
require "rbconfig"

# Every Ruby process that the suite starts, and every one that those start,
# runs without Bundler's setup of the whole bundle and loads the gems that the
# bundle locks.
class LockedGemsTest < Minitest::Test
  parallelize_me!

  # What a Ruby process reports about itself: how many files of Bundler's setup
  # it loaded, and the version of Prism that it loads.
  REPORT = 'print($LOADED_FEATURES.grep(/bundler.setup/).size, " ", (require "prism"; Prism::VERSION))'
  # A Ruby process that prints its report and then the report of one that it
  # starts.
  PARENT = "#{REPORT}; print(' ', IO.popen([ARGV[0], '-e', ARGV[1]], &:read))".freeze
  # What a Ruby process reports about Prism: the path of the compiled library
  # that it loads.
  LIBRARY = 'require "prism"; print($LOADED_FEATURES.grep(/prism\.(?:so|bundle)\z/).first)'
  private_constant(:REPORT, :PARENT, :LIBRARY)

  def report_of(*command)
    out, err, status = ChildRun.capture3(*command)

    assert_predicate(status, :success?, err)
    out
  end

  def test_a_process_that_childrun_starts_loads_the_locked_prism_without_the_bundles_setup
    assert_equal("0 #{Prism::VERSION}", report_of(RbConfig.ruby, "-e", REPORT))
  end

  def test_a_process_that_such_a_process_starts_runs_so_too
    expected = "0 #{Prism::VERSION} 0 #{Prism::VERSION}"

    assert_equal(expected, report_of(RbConfig.ruby, "-e", PARENT, RbConfig.ruby, REPORT))
  end

  def test_a_process_that_the_isolations_spawn_runs_so_too
    reader, writer = IO.pipe
    pid = UnbundledIsolations::UnbundledProcess.new.spawn(RbConfig.ruby, "-e", REPORT, out: writer)
    writer.close
    Process.wait(pid)

    assert_equal("0 #{Prism::VERSION}", reader.read)
  ensure
    reader&.close
  end

  # Whether the compiled library at +path+ is in a folder of the Prism that the
  # projects' Ruby installed, which is the suite's when the projects run on
  # the suite's Ruby.
  def installed_by_projects_ruby?(path)
    folders = ProjectsRuby.gems.require_paths(%w[prism]).map { |folder| File.join(File.expand_path(folder), "") }
    folders.any? { |folder| File.expand_path(path).start_with?(folder) }
  end

  def test_a_process_of_the_projects_ruby_loads_the_compiled_prism_that_its_ruby_installed
    path = report_of(ProjectsRuby.gems.ruby, "-e", LIBRARY)

    assert(installed_by_projects_ruby?(path), "#{path} is another Ruby's.")
  end

  def test_a_process_of_the_projects_ruby_that_a_process_of_the_suites_ruby_starts_runs_so_too
    path = report_of(RbConfig.ruby, "-e", "print(IO.popen(ARGV, &:read))", ProjectsRuby.gems.ruby, "-e", LIBRARY)

    assert(installed_by_projects_ruby?(path), "#{path} is another Ruby's.")
  end

  def test_a_command_gets_the_environment_in_front_of_it
    assert_equal([LockedGems.environment, "ruby", "-e", "nil"], LockedGems.unbundled(%w[ruby -e nil]))
  end

  def test_the_environment_that_a_command_begins_with_wins
    given = { TMPDIR: "x" }.transform_keys(&:to_s)
    environment, *program = LockedGems.unbundled([given, "ruby"])

    assert_equal([LockedGems.environment.merge(given), ["ruby"]], [environment, program])
  end

  # The program that RUBYOPT requires is in the first folder of the RUBYLIB
  # that the command replaces.
  def test_a_command_that_gives_its_own_rubylib_gets_no_rubyopt_from_the_environment
    given = { RUBYLIB: "lib" }.transform_keys(&:to_s)
    environment, = LockedGems.unbundled([given, "ruby"])

    assert_equal([nil, "lib"], environment.values_at("RUBYOPT", "RUBYLIB"))
  end
end
