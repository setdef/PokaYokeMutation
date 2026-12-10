# frozen_string_literal: true

require_relative("fixtures/lean_ruby")
require_relative("support/child_run")
require_relative("support/locked_gems")
require_relative("test_helper")
require "open3"

# What ChildRun gives for a child that finishes: what Open3 gives.
class ChildRunTest < Minitest::Test
  parallelize_me!

  def test_a_child_that_finishes_gives_what_capture3_gives
    command = [*LeanRuby::COMMAND, "-e", "print(ARGV.first + $stdin.read); warn('err'); exit(3)", "out"]
    expected = Open3.capture3(LockedGems.environment, *command, stdin_data: "!")
    given = ChildRun.capture3(*command, stdin_data: "!")

    assert_equal([*expected.first(2), 3], [*given.first(2), given.last.exitstatus])
    assert_equal(expected.first(2).map!(&:encoding), given.first(2).map!(&:encoding))
  end

  def test_a_child_that_finishes_gives_what_capture2e_gives
    command = [*LeanRuby::COMMAND, "-e", "$stdout.sync = true; print('out'); warn('err'); exit(3)"]
    given = ChildRun.capture2e(*command)

    assert_equal(["outerr\n", 3], [given.first, given.last.exitstatus])
  end

  def test_popen3_waits_for_a_child_that_its_block_leaves_running
    command = [*LeanRuby::COMMAND, "-e", "$stdin.read; sleep(0.5); exit(4)"]
    child = ChildRun.popen3(*command) { |_input, _output, _errors, waiter| waiter }

    assert_equal([false, 4], [child.alive?, child.value.exitstatus])
  end

  def test_popen3_gives_what_its_block_gives_and_the_childs_output
    given = ChildRun.popen3(*LeanRuby::COMMAND, "-e", "print($stdin.read.upcase)") do |input, output|
      input.write("hi")
      input.close
      output.read
    end

    assert_equal("HI", given)
  end
end
