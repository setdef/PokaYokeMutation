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

  def test_an_exception_from_a_parallel_worker_stops_the_run_the_same_way
    _, err, status = run_tests("parallelize_me!\ndef test_exits = exit(false)")

    refute_predicate(status, :success?)
    assert_includes(err, "The tests that were running: StopsTest#test_exits.")
    assert_match(/stops_test\.rb:5:in .*\(SystemExit\).*parallel\.rb/m, err)
  end
end

# What StoppedRun writes, and when, with no process of its own. Two of these
# tests swap $stderr, which every thread shares, so the class isn't parallel.
class StoppedRunReportTest < Minitest::Test
  def report(names)
    out = StringIO.new
    StoppedRun.report(RuntimeError.new("boom"), names, out)
    out.string
  end

  def test_a_report_without_a_running_test_says_that_none_was
    text = report([])

    assert_includes(text, "No test was running.")
    assert_includes(text, "boom (RuntimeError)")
  end

  def test_a_report_names_each_running_test
    assert_includes(report(%w[A#a B#b]), "The tests that were running: A#a, B#b.")
  end

  def test_a_run_that_ends_prints_nothing_of_a_stop
    ended = Class.new { prepend(StoppedRun::Run) }
    ended.define_method(:run) { |*| :ended }

    _, err = capture_io { assert_equal(:ended, ended.new.run) }

    assert_empty(err)
  end

  def test_a_run_that_an_exception_leaves_prints_the_report_and_lets_the_exception_go
    stopped = Class.new { prepend(StoppedRun::Run) }
    stopped.define_method(:run) { |*| raise(IOError, "stopped") }

    _, err = capture_io { assert_raises(IOError) { stopped.new.run } }

    assert_includes(err, "The run of the tests stopped")
    assert_includes(err, "stopped (IOError)")
  end
end
