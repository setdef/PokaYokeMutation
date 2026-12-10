# frozen_string_literal: true

require_relative("support/child_run")
require_relative("test_helper")
require "rbconfig"
require "tmpdir"

# Whether a run of tests that an exception leaves, past the capture of
# Minitest, names the exception, where it was raised, and the test that was
# running, and still fails. Each run is a process of its own, which loads
# test_helper as the suite's files do, because the exception ends the run
# that it leaves. COVERAGE is "off" there, since the run measures nothing.
class StoppedRunTest < Minitest::Test
  parallelize_me!

  HELPER = File.expand_path("test_helper.rb", __dir__)
  private_constant(:HELPER)

  # The gems that test_helper loads, at the versions that the bundle locks,
  # with coverage off.
  def environment
    gems = LockedGems.environment([*LockedGems.needed, "simplecov", "concurrent-ruby"])
    gems.merge({ COVERAGE: "off" }.transform_keys(&:to_s))
  end

  # What a run of a test class whose body is +body+ gives: its standard
  # output, its standard error, and its status.
  def run_tests(body)
    Dir.mktmpdir("pym-stopped-run-") do |folder|
      file = File.join(folder, "stops_test.rb")
      File.write(file, <<~RUBY)
        require #{HELPER.dump}

        class StopsTest < Minitest::Test
        #{body}
        end
      RUBY
      ChildRun.capture3(environment, RbConfig.ruby, file, chdir: folder)
    end
  end

  def test_a_test_that_exits_stops_the_run_with_the_exit_and_the_test_named
    _, err, status = run_tests("def test_exits = exit(false)")

    refute_predicate(status, :success?)
    assert_includes(err, "The tests that were running: StopsTest#test_exits.")
    assert_match(/stops_test\.rb:4:in .*\(SystemExit\)/, err)
  end

  def test_a_run_that_ends_prints_nothing_of_a_stop
    _, err, status = run_tests("def test_passes = assert(true)")

    assert_predicate(status, :success?, err)
    refute_includes(err, "The run of the tests stopped")
  end
end
