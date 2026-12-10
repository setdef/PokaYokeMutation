# frozen_string_literal: true

# A wait that looks again until a deadline. It requires nothing from the
# suite, so that a program that a test starts can load it too.
module Polling
  # The seconds of the system's monotonic clock.
  MONOTONIC = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
  private_constant(:MONOTONIC)

  # The first true value that the block gives, looking every +every+ seconds,
  # or nil once +seconds+ have passed with none on +clock+, a callable that
  # gives seconds, which is the monotonic clock unless a caller gives another.
  def self.within(seconds, every: 0.05, clock: MONOTONIC)
    deadline = clock.call + seconds
    until (found = yield)
      return if clock.call > deadline

      sleep(every)
    end
    found
  end

  # Whether the block gives a true value within +seconds+.
  def self.within?(seconds, every: 0.05, &)
    !within(seconds, every:, &).nil?
  end
end
