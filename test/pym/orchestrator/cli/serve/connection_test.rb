# frozen_string_literal: true

require "stringio"
require_relative("../../../../test_helper")
require "pym/orchestrator/cli/serve/connection"
require "pym/orchestrator/failures/output_closed"

module PokaYokeMutation
  # Checks what a client's connection hands the server to read and write, and
  # that it closes when the serving ends.
  class ServeConnectionTest < Minitest::Test
    parallelize_me!

    # Stands in for a connection that the client has reset: every write fails.
    class Reset < StringIO
      def write(*)
        raise(Errno::ECONNRESET)
      end
    end

    def test_a_write_to_a_connection_that_the_client_reset_is_an_output_that_has_gone
      connection = Orchestrator::CLI::Serve::Connection.new(Reset.new)

      assert_raises(Orchestrator::Failures::OutputClosed) { connection.serve { |_input, output| output.write("text") } }
    end

    def test_the_connection_is_closed_however_the_serving_ends
      socket = StringIO.new
      connection = Orchestrator::CLI::Serve::Connection.new(socket)

      assert_raises(ArgumentError) { connection.serve { raise(ArgumentError) } }
      assert_predicate(socket, :closed?)
    end

    def test_the_serving_gives_what_the_block_gives
      assert_equal(:served, Orchestrator::CLI::Serve::Connection.new(StringIO.new).serve { :served })
    end
  end
end
