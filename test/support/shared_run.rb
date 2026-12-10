# frozen_string_literal: true

require_relative("../test_helper")

# One run that several tests check, made once, by whichever test asks
# first, while the others wait for it. Each test that asks has its own
# bound stopped for as long as the run takes, so a slow run costs no test
# its bound, and a run that fails fails each test that asks with the
# run's error. The run has a bound of its own, in what it waits for: a
# ChildRun with a RunProgress ends it once it makes no progress, and that
# is the one place for the run's time.
class SharedRun
  def initialize
    @lock = Mutex.new
    @result = nil
  end

  def outcome(&run)
    result = TimeBound.unbounded { @lock.synchronize { @result ||= attempt(&run) } }
    result.call
  end

  private def attempt
    outcome = yield
    -> { outcome }
  rescue => e
    -> { raise(e) }
  end
end
