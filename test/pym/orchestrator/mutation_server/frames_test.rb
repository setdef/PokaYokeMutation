# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/mutation_server/frames"
require "stringio"

module PokaYokeMutation
  # Checks how the server cuts the client's bytes into messages, and what it
  # makes of bytes that break the framing.
  class MutationServerFramesTest < Minitest::Test
    parallelize_me!

    Frames = Orchestrator::MutationServer::Frames
    Fault = Orchestrator::MutationServer::Fault
    private_constant(:Frames, :Fault)

    # Gives its text a few bytes at a time, as a pipe can.
    class Trickle
      def initialize(text, size)
        @chunks = text.b.chars.each_slice(size).map(&:join)
      end

      def readpartial(_bytes)
        @chunks.shift || raise(EOFError)
      end
    end

    # Fails as a connection that broke does, as the first read, or after a
    # message.
    class Broken
      def initialize(text, error)
        @text = text
        @error = error
      end

      def readpartial(_bytes)
        taken
      end

      def read_nonblock(_bytes, exception:)
        raise(ArgumentError) if exception

        taken
      end

      private def taken
        text = @text.slice!(0..)
        text.empty? ? raise(@error) : text
      end
    end

    def frame(body, header = "Content-Length: #{body.bytesize}")
      "#{header}\r\n\r\n#{body}"
    end

    def every(input, **limits)
      frames = Frames.new(input, **limits)
      taken = []
      while (taken.size < 10) && (message = frames.next)
        taken << message
      end
      taken.map { |one| one.is_a?(Fault) ? [one.code, one.message] : one.text }
    end

    def test_it_gives_the_body_of_each_message_and_nothing_once_the_input_ends
      assert_equal(["{}", "[1]"], every(StringIO.new(frame("{}") + frame("[1]"))))
    end

    def test_it_waits_for_a_message_that_comes_a_byte_at_a_time
      assert_equal(['{"a":"é"}'.b], every(Trickle.new(frame('{"a":"é"}'), 1)))
    end

    def test_it_reads_the_length_in_any_case_beside_other_fields
      header = "Content-Type: application/vscode-jsonrpc; charset=utf-8\r\ncontent-length: 2"

      assert_equal(["{}"], every(StringIO.new(frame("{}", header))))
    end

    def test_a_header_with_no_length_is_a_parse_error_and_the_next_message_still_comes
      input = StringIO.new(frame("{}", "Content-Type: x") + frame("{}"))

      assert_equal([[-32_700, "The message has no Content-Length field."], "{}"], every(input))
    end

    def test_a_length_that_isnt_a_whole_number_is_a_parse_error
      assert_equal(
        [[-32_700, 'The Content-Length field "-1" isn\'t a whole number of bytes.']],
        every(StringIO.new("Content-Length: -1\r\n\r\n"))
      )
    end

    def test_two_lengths_that_differ_are_a_parse_error
      header = "Content-Length: 2\r\nContent-Length: 3"

      assert_equal([[-32_700, "The message has 2 Content-Length fields."]], every(StringIO.new(frame("{}", header))))
    end

    def test_a_body_longer_than_the_server_reads_is_skipped_and_the_next_message_comes
      frames = Frames.new(StringIO.new(frame("1234567") + frame("{}")), body_limit: 6)

      assert_equal(
        [[-32_700, "The message's body is 7 bytes, more than the 6 that it reads."], "{}"],
        [frames.next.then { |fault| [fault.code, fault.message] }, frames.next.text]
      )
    end

    def test_a_long_body_that_comes_a_byte_at_a_time_is_skipped_as_it_comes
      frames = Frames.new(Trickle.new(frame("1234567") + frame("{}"), 1), body_limit: 6)

      assert_equal([-32_700, "{}"], [frames.next.code, frames.next.text])
    end

    def test_a_header_longer_than_the_server_reads_is_a_parse_error_and_what_follows_is_read_afresh
      frames = Frames.new(StringIO.new("x" * 40), head_limit: 16)

      assert_equal(
        [-32_700, "The message's header is longer than 16 bytes."],
        frames.next.then { |fault| [fault.code, fault.message] }
      )
    end

    def test_a_header_longer_than_the_server_reads_is_a_parse_error_when_its_end_comes_with_it_and_its_body_is_skipped
      long = frame("{}", "X-Pad: #{'a' * 30}\r\nContent-Length: 2")

      assert_equal(
        [[-32_700, "The message's header is longer than 20 bytes."], "[1]"],
        every(StringIO.new("#{long}#{frame('[1]')}"), head_limit: 20)
      )
    end

    def test_a_message_cut_short_by_the_end_of_the_input_is_dropped
      assert_empty(every(StringIO.new("#{frame('{}')}Content-Length: 9\r\n\r\n{")).drop(1))
    end

    def test_a_pump_takes_what_has_come_without_waiting_and_sees_the_end_of_the_input
      reader, writer = IO.pipe
      writer.write(frame("{}"))
      frames = Frames.new(reader)
      frames.pump
      ended = frames.ended?
      writer.close
      frames.pump

      assert_equal([false, true, "{}", nil], [ended, frames.ended?, frames.next.text, frames.next])
    ensure
      reader&.close
    end

    def test_a_connection_that_breaks_ends_the_input_as_one_that_closes_does
      [Errno::ECONNRESET, Errno::ECONNABORTED].each do |error|
        assert_equal(["{}"], every(Broken.new(+frame("{}"), error)), error.name)
      end
    end

    def test_a_connection_that_breaks_ends_the_input_that_is_read_without_waiting
      [Errno::ECONNRESET, Errno::ECONNABORTED].each do |error|
        frames = Frames.new(Broken.new(+frame("{}"), error))
        frames.pump

        assert_equal([true, "{}"], [frames.ended?, frames.next.text], error.name)
      end
    end
  end
end
