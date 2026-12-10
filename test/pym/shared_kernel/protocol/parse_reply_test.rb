# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/shared_kernel/protocol/parse_reply"

module PokaYokeMutation
  class ParseReplyTest < Minitest::Test
    parallelize_me!

    Reply = SharedKernel::Protocol::ParseReply
    private_constant(:Reply)

    def test_a_line_gives_its_verdicts_in_order
      verdicts = [true, false, false].map { |valid| Reply.verdict(valid) }

      assert_equal([true, false, false], Reply.read("#{verdicts.join}\n", 3))
    end

    def test_each_verdict_is_one_character
      assert_equal(%w[1 0], [Reply.verdict(true), Reply.verdict(false)])
    end

    def test_anything_else_raises_with_the_line
      lines = ["oops", "", "2", "t", "10", " 1", "{\"valid\":[true]}"]
      errors = lines.map { |line| assert_raises(ArgumentError) { Reply.read(line, 1) } }

      assert_equal(lines.map { |line| "Not 1 verdict(s): #{line.strip}" }, errors.map(&:message))
    end

    def test_the_error_counts_the_verdicts_it_expected
      error = assert_raises(ArgumentError) { Reply.read("1\n", 2) }

      assert_equal("Not 2 verdict(s): 1", error.message)
    end
  end
end
