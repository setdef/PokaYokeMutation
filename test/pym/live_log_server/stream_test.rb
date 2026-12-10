# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/live_log_server/stream"

module PokaYokeMutation
  # Checks the events of the report's server: each page that listens hears every
  # event, those from before it came first.
  class LiveLogServerStreamTest < Minitest::Test
    parallelize_me!

    Stream = LiveLogServer::Stream
    private_constant(:Stream)

    # A page that listens, and what it was sent.
    class Listener
      attr_reader :heard

      def initialize
        @heard = +""
        @listening = false
      end

      def queue(bytes)
        @heard << bytes
      end

      def listen
        @listening = true
      end

      def listening?
        @listening
      end
    end

    def events(heard)
      heard.split("\r\n\r\n", 2).last
    end

    def test_a_page_that_comes_late_hears_every_event_from_before_it_first
      stream = Stream.new
      stream.add('{"id":"1"}')
      page = Listener.new
      stream.join(page)
      stream.add('{"id":"2"}')

      assert_predicate(page, :listening?)
      assert_equal(
        "event: mutant-tested\ndata: {\"id\":\"1\"}\n\nevent: mutant-tested\ndata: {\"id\":\"2\"}\n\n",
        events(page.heard)
      )
    end

    def test_the_answer_to_a_page_is_an_event_stream_that_no_cache_keeps
      page = Listener.new
      Stream.new.join(page)

      assert(page.heard.start_with?("HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n"))
      assert_includes(page.heard, "Cache-Control: no-store\r\n")
    end

    def test_the_end_is_one_finished_event_however_often_it_comes
      stream = Stream.new
      page = Listener.new
      stream.join(page)
      stream.finish
      stream.finish
      late = Listener.new
      stream.join(late)

      assert_equal("event: finished\ndata: null\n\n", events(page.heard))
      assert_equal("event: finished\ndata: null\n\n", events(late.heard))
    end

    def test_a_page_that_left_hears_nothing_more
      stream = Stream.new
      page = Listener.new
      stream.join(page)
      stream.leave(page)
      stream.add("{}")

      assert_equal("", events(page.heard))
    end
  end
end
