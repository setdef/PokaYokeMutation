# frozen_string_literal: true

require_relative("../../support/real_time_fake_socket")
require "pym/live_log_server/connection"

module PokaYokeMutation
  # Checks how one browser's connection to the report's server writes what
  # waits for it, and when it closes.
  class LiveLogServerConnectionTest < Minitest::Test
    parallelize_me!

    include RealTimeFakeSocket

    Connection = LiveLogServer::Connection
    private_constant(:Connection)

    def test_an_answer_is_written_as_the_socket_takes_it_and_then_the_connection_closes
      socket = FakeSocket.new(takes: 3)
      connection = Connection.new(socket, 10)
      connection.answer("abcdef")
      connection.flush

      assert_predicate(connection, :waiting?)
      connection.flush

      assert_equal("abcdef", socket.written)
      assert_predicate(connection, :closed?)
    end

    def test_a_listening_connection_stays_open_once_it_has_written_everything
      connection = Connection.new(FakeSocket.new, 10)
      connection.listen
      connection.queue("event")
      connection.flush

      refute_predicate(connection, :waiting?)
      refute_predicate(connection, :closed?)
    end

    def test_a_socket_that_takes_nothing_keeps_what_waits
      connection = Connection.new(FakeSocket.new(takes: 0), 10)
      connection.queue("event")
      connection.flush

      assert_predicate(connection, :waiting?)
    end

    def test_a_socket_that_fails_to_take_closes_the_connection
      connection = Connection.new(FakeSocket.new(takes: Errno::EPIPE.new), 10)
      connection.queue("event")
      connection.flush

      assert_predicate(connection, :closed?)
      refute_predicate(connection, :waiting?)
    end

    def test_a_page_that_leaves_more_than_64_mib_unread_is_dropped
      connection = Connection.new(FakeSocket.new(takes: 0), 10)
      connection.queue("x" * (64 * 1024 * 1024))

      refute_predicate(connection, :closed?)
      connection.queue("x")

      assert_predicate(connection, :closed?)
    end

    def test_a_closed_connection_stays_closed_when_it_is_answered_or_listens
      connection = Connection.new(FakeSocket.new, 10)
      connection.close
      connection.answer("late")
      connection.listen

      assert_predicate(connection, :closed?)
    end

    def test_closing_twice_closes_the_socket_once
      socket = FakeSocket.new
      connection = Connection.new(socket, 10)
      connection.close
      socket.define_singleton_method(:close) { raise(IOError, "closed stream") }
      connection.close

      assert_predicate(connection, :closed?)
    end

    def test_its_io_is_its_socket
      socket = FakeSocket.new

      assert_same(socket, Connection.new(socket, 10).to_io)
    end
  end
end
