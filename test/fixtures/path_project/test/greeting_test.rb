# frozen_string_literal: true

require "test_helper"

# Fails in every process that runs the project's poka-yokes, the green rabbit
# test's included, unless the process has the PATH that the test that runs
# `pym` says the person started it with (EXPECTED_PATH), and finds the Ruby of
# that PATH (EXPECTED_RUBY) when it starts `ruby` by name.
class GreetingTest < Minitest::Test
  def test_the_path_is_the_one_that_pym_was_started_with
    assert_equal(ENV.fetch("EXPECTED_PATH"), ENV.fetch("PATH"))
  end

  def test_a_command_started_by_name_is_the_one_that_the_path_finds
    found, = Open3.capture2("ruby", "-e", "print(RbConfig.ruby)")

    assert(File.identical?(ENV.fetch("EXPECTED_RUBY"), found), "Found #{found}.")
  end

  def test_greets_by_name
    assert_equal("Hello, Ada!", Greeting.for("Ada"))
  end
end
