# frozen_string_literal: true

require_relative("support/child_run")
require_relative("test_helper")
require "rbconfig"
require "tmpdir"

# Checks that tasks/test_files.rb, which the test task requires to run the
# whole suite, stops when COVERAGE is "off". The Rake task of
# `rake "gate:impact"` sets that for the run of one test file, since one file
# can't meet the coverage minimums that the whole suite meets, and a shell that
# still has that setting would otherwise run the whole suite without them.
class TestFilesTest < Minitest::Test
  parallelize_me!

  SCRIPT = File.expand_path("../tasks/test_files.rb", __dir__)
  private_constant(:SCRIPT)

  # What the script gives when it starts in an empty folder, which has no test
  # files for it to load, with +coverage+ as the value of COVERAGE. A script that
  # doesn't stop there loads none of this suite's files.
  def run_in_an_empty_folder(coverage)
    Dir.mktmpdir("pym-test-files-") do |folder|
      environment = { COVERAGE: coverage }.transform_keys(&:to_s)
      ChildRun.capture3(environment, RbConfig.ruby, SCRIPT, chdir: folder)
    end
  end

  def test_the_suite_refuses_to_run_with_coverage_off
    _, err, status = run_in_an_empty_folder("off")

    refute_predicate(status, :success?)
    assert_includes(err, "COVERAGE=off")
  end

  def test_the_suite_runs_with_coverage_on
    _, err, status = run_in_an_empty_folder(nil)

    assert_predicate(status, :success?, err)
  end
end
