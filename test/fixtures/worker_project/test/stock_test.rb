# frozen_string_literal: true

require "test_helper"

# Each run of the test writes a file of its own to the folder that
# WORKER_RECORDS names: the run's PYM_WORKER, read as the test
# runs, and the times that the test started and ended, so that the runs that
# ran at the same moment can be found.
class StockTest < Minitest::Test
  def test_what_is_left_keeps_the_reserve
    started = Time.now.to_f
    sleep(0.5)
    record(started)

    assert_equal(7, Stock.left(10, 0))
  end

  # Writes the record under another name, then renames it, so that a run that
  # ends while it writes leaves no empty .json file for the test to read.
  private def record(started)
    path = File.join(ENV.fetch("WORKER_RECORDS"), "#{Process.pid}-#{rand(1 << 32)}.json")
    File.write("#{path}.part", JSON.generate([ENV.fetch("PYM_WORKER", nil), started, Time.now.to_f]))
    File.rename("#{path}.part", path)
  end
end
