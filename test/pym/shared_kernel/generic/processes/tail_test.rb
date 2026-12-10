# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/tail"

module PokaYokeMutation
  # The end of a process's standard error that a message shows: its last lines,
  # from no more than a fixed number of bytes, however much the process wrote.
  class TailTest < Minitest::Test
    parallelize_me!

    def tail(*chunks)
      tail = SharedKernel::Generic::Processes::Tail.new
      chunks.each { |chunk| tail << chunk }
      tail.to_s
    end

    def test_the_end_of_standard_error_is_the_last_lines
      lines = (1..25).map { |number| "line #{number}\n" }

      assert_equal(lines.last(20).join, tail(lines.join))
    end

    def test_a_process_that_wrote_nothing_has_an_empty_end
      assert_equal("", tail)
    end

    def test_the_end_is_valid_text_whatever_bytes_a_poka_yoke_wrote
      text = tail("before\n\xFF\xFE after\n".b)

      assert_equal([true, "before\n\uFFFD\uFFFD after\n"], [text.valid_encoding?, text])
    end

    def test_chunks_that_end_in_the_middle_of_a_line_join_into_it
      assert_equal("one\ntwo\n", tail("one\nt", "wo\n"))
    end

    def test_the_end_of_a_long_run_of_writes_is_the_last_lines_of_the_last_bytes
      chunks = (1..10_000).map { |number| "line #{number}\n" }
      expected = chunks.last(20).join

      assert_equal(expected, tail(*chunks))
    end

    def test_a_line_longer_than_the_bound_shows_its_last_bytes
      text = tail("a" * (8192 * 3), "z\n")

      assert_equal(["#{'a' * 8190}z\n", 8192], [text, text.bytesize])
    end

    def test_what_it_keeps_stays_near_the_bound_however_much_is_written
      kept = SharedKernel::Generic::Processes::Tail.new
      100.times { kept << ("x" * 100_000) }

      assert_operator(kept.instance_variable_get(:@bytes).bytesize, :<=, 16_384)
    end
  end
end
