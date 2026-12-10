# frozen_string_literal: true

require_relative("../test_helper")

# A pipe whose first reads a signal interrupts, as macOS interrupts a read
# that waits its turn while a writer copies into the pipe, and that then
# gives one chunk for every read.
class InterruptedPipe
  attr_reader :reads

  def initialize(interruptions, chunk)
    @interruptions = interruptions
    @chunk = chunk
    @reads = 0
  end

  def read_nonblock(_bytes, exception: true)
    raise(ArgumentError, "A read that raises for an empty pipe") if exception

    @reads += 1
    raise(Errno::EINTR) if @reads <= @interruptions

    @chunk
  end
end
