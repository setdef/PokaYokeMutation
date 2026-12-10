# frozen_string_literal: true

require_relative "fixtures/polling"
require_relative "test_helper"

# How a test waits for something that another process does.
class PollingTest < Minitest::Test
  parallelize_me!

  def test_a_wait_gives_the_first_true_value_that_the_block_gives
    looks = 0

    assert_equal(:ready, Polling.within(30, every: 0.001) { :ready if (looks += 1) == 3 })
    assert_equal(3, looks)
  end

  def test_a_wait_gives_nil_once_its_seconds_have_passed
    assert_nil(Polling.within(0, every: 0.001) { false })
  end

  def test_a_wait_that_ends_in_time_says_so
    assert(Polling.within?(30, every: 0.001) { true })
  end

  def test_a_wait_that_ends_too_late_says_so
    refute(Polling.within?(0, every: 0.001) { false })
  end
end
