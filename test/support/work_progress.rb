# frozen_string_literal: true

require_relative("../test_helper")

# Whether work that a test does goes on, in place of how long it takes, which
# on a busy computer says nothing of whether the work is right: a block of work
# counts each step it finishes, and the work is over once it has finished none
# for the seconds that it was given. A step that costs milliseconds on an idle
# computer and seconds on a busy one never reaches a bound of tens of seconds,
# and work that has hung, or loops, does. The seconds are on +clock+, a callable
# that gives them, which is the suite's clock without the seconds that the disk
# kept the tests waiting (see DiskWaits) unless a test gives another.
class WorkProgress
  # The failure of work that ended because it finished no step for the seconds
  # that it was given.
  class Stalled < Minitest::Assertion
  end

  # How often the watch looks at the work, in seconds.
  EVERY = 0.05
  private_constant(:EVERY)

  # What the block gives. It runs in the calling thread and gets the
  # WorkProgress, to tell it +step+ each time it finishes a step. A task on a
  # thread of its own looks every EVERY seconds, and once the block has gone
  # +stalled+ seconds with no step, it raises Stalled in the calling thread,
  # saying what +work+ was.
  def self.watching(work, stalled:, clock: DiskWaits.suite.method(:counted))
    progress = new(clock)
    watched = Thread.current
    watch = Concurrent::TimerTask.execute(execution_interval: EVERY) do |task|
      next if progress.quiet_seconds <= stalled

      task.shutdown
      watched.raise(Stalled, "#{work} finished no step for #{stalled} seconds.")
    end
    yield(progress)
  ensure
    watch&.shutdown
  end

  def initialize(clock)
    @clock = clock
    @since = clock.call
  end

  # Records that the work finished a step.
  def step
    @since = @clock.call
    nil
  end

  # How long ago the work last finished a step, or began, in seconds.
  def quiet_seconds
    @clock.call - @since
  end
end
