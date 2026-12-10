# frozen_string_literal: true

require_relative("../test_helper")

# A clock that moves only when a test moves it, in seconds, so that no test
# waits.
class ManualClock
  def initialize(start = 0.0)
    @now = start
  end

  def call
    @now
  end

  def advance(seconds)
    @now += seconds
    nil
  end
end
