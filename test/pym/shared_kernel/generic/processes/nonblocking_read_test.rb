# frozen_string_literal: true

require_relative("../../../../support/interrupted_pipe")
require "pym/shared_kernel/generic/processes/nonblocking_read"

module PokaYokeMutation
  # A read of what a pipe holds now, which a signal can interrupt on macOS.
  class NonblockingReadTest < Minitest::Test
    parallelize_me!

    def test_a_read_that_a_signal_interrupts_reads_again
      pipe = InterruptedPipe.new(2, "line\n")

      assert_equal(["line\n", 3], [SharedKernel::Generic::Processes::NonblockingRead.call(pipe, 8), pipe.reads])
    end

    def test_an_empty_pipe_and_an_ended_one_answer_as_ruby_does
      reader, writer = IO.pipe
      read = SharedKernel::Generic::Processes::NonblockingRead
      empty = read.call(reader, 8)
      writer.write("ab")
      writer.close

      assert_equal([:wait_readable, "a", "b", nil], [empty, *Array.new(3) { read.call(reader, 1) }])
    ensure
      reader&.close
    end
  end
end
