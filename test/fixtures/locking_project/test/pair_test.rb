# frozen_string_literal: true

require_relative "test_helper"
require "rbconfig"

# One poka-yoke runs both methods, so each of their red rabbits runs through it.
# The green rabbit test passes and leaves the file `hold`. With each red rabbit,
# the poka-yoke then starts a process that holds a lock until something ends it.
class PairTest < Minitest::Test
  HOLD = File.expand_path("../hold", __dir__)
  HOLDER = "held = Held.in(ARGV.first)\nsleep\nheld"
  private_constant(:HOLD, :HOLDER)

  def test_pair
    hold if File.exist?(HOLD)

    assert_equal([2, 4], [Pair.first, Pair.second])
    File.write(HOLD, "")
  end

  def hold
    Process.spawn(RbConfig.ruby, "--disable=gems,rubyopt", "-r", File.expand_path("held", __dir__), "-e", HOLDER, LOCKS)
    File.write(File.expand_path("../running", __dir__), "")
    sleep
  end
end
