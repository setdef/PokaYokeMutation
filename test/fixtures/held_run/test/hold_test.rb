# frozen_string_literal: true

require_relative("test_helper")

# Laid over the sample project, this makes the green rabbit test wait on a
# named pipe that nothing ever writes to, so that only a signal ends the
# verification. The test that sends the signal makes the pipe.
class HoldTest < Minitest::Test
  def test_waits_for_a_signal
    assert_empty(File.read("hold"), "The hold ended.")
  end
end
