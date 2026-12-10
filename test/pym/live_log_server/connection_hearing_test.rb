# frozen_string_literal: true

require_relative("../../support/real_time_fake_socket")
require "pym/live_log_server/connection"

module PokaYokeMutation
  # Checks how one browser's connection to the report's server hears the head
  # of its request, by its deadline.
  class LiveLogServerConnectionHearingTest < Minitest::Test
    parallelize_me!

    include RealTimeFakeSocket

    Connection = LiveLogServer::Connection
    private_constant(:Connection)

    def test_it_gives_the_head_once_the_blank_line_that_ends_it_has_come
      connection = Connection.new(FakeSocket.new(reads: ["GET / HTTP/1.1\r\n", "Host: x\r\n\r\nrest"]), 10)

      assert_nil(connection.hear)
      assert_equal("GET / HTTP/1.1\r\nHost: x", connection.hear)
    end

    def test_it_gives_nothing_while_the_socket_has_nothing
      assert_nil(Connection.new(FakeSocket.new(reads: [:wait_readable]), 10).hear)
    end

    def test_a_head_longer_than_8_kib_closes_the_connection
      connection = Connection.new(FakeSocket.new(reads: ["x" * 8193]), 10)
      connection.hear

      assert_predicate(connection, :closed?)
    end

    def test_a_socket_that_ends_or_fails_closes_the_connection
      [nil, Errno::ECONNRESET.new].each do |reply|
        connection = Connection.new(FakeSocket.new(reads: [reply]), 10)

        assert_nil(connection.hear)
        assert_predicate(connection, :closed?)
      end
    end

    def test_what_a_listening_page_sends_is_read_and_left
      socket = FakeSocket.new(reads: ["GET / HTTP/1.1\r\n\r\n", "more"])
      connection = Connection.new(socket, 10)
      connection.hear
      connection.listen

      assert_nil(connection.hear)
      refute_predicate(connection, :closed?)
    end

    def test_a_connection_still_hearing_its_head_closes_at_its_deadline
      connection = Connection.new(FakeSocket.new, 10)
      connection.expire(9.9)

      refute_predicate(connection, :closed?)
      connection.expire(10)

      assert_predicate(connection, :closed?)
    end

    def test_a_listening_connection_has_no_deadline
      connection = Connection.new(FakeSocket.new, 10)
      connection.listen
      connection.expire(11)

      refute_predicate(connection, :closed?)
    end

    def test_only_a_connection_still_hearing_its_head_has_a_deadline
      connection = Connection.new(FakeSocket.new, 10.0)

      assert_in_delta(10.0, connection.deadline)
      connection.listen

      assert_nil(connection.deadline)
    end
  end
end
