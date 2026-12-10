# frozen_string_literal: true

require_relative("../../support/real_time_server_case")
require "pym/live_log_server"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # Checks how the report's server ends: when its input ends, after it has sent
  # `finished`, and how it starts as a process's program.
  class LiveLogServerServerEndTest < Minitest::Test
    parallelize_me!

    include RealTimeServerCase

    # Stands in for the listener or the run's pipe, readable, with nothing to take.
    class Spurious
      def initialize
        @reader, @writer = IO.pipe
        @writer.write("x")
      end

      def to_io
        @reader
      end

      def accept_nonblock(exception:)
        exception ? raise(ArgumentError) : :wait_readable
      end

      def read_nonblock(_bytes, exception:)
        exception ? raise(ArgumentError) : :wait_readable
      end

      def closed?
        false
      end

      def close
        [@reader, @writer].each(&:close)
      end
    end

    def test_the_end_of_its_input_sends_finished_and_ends_it_once_the_page_has_heard
      events = connect("/#{TOKEN}/events")
      heard(events, "\r\n\r\n")
      @run.close

      assert_includes(heard(events, "finished"), "event: finished\ndata: null\n\n")
      assert_predicate(@server, :done?)
    end

    def test_it_takes_no_connection_once_its_input_has_ended
      @run.close
      @server.step(0.02)

      assert_raises(SystemCallError) { connect("/#{TOKEN}/") }
    end

    def test_it_ends_after_two_seconds_when_a_page_reads_nothing_of_what_waits
      heard(connect("/#{TOKEN}/events"), "\r\n\r\n")
      line = "#{'x' * 65_535}\n"
      64.times { @server.step(0.01) until @run.write_nonblock(line, exception: false).is_a?(Integer) }
      @run.close
      10.times { @server.step(0.02) }

      refute_predicate(@server, :done?)
      @clock.advance(2)

      assert_predicate(@server, :done?)
    end

    def test_a_step_that_finds_nothing_to_take_where_select_saw_some_changes_nothing
      listener = Spurious.new
      input = Spurious.new
      server = LiveLogServer::Server.new(listener, input, site(1), clock: @clock)
      server.step(0.02)

      assert_nil(server.wait)
      refute_predicate(server, :done?)
    ensure
      [listener, input].each(&:close)
    end

    def test_its_program_reads_the_token_gives_its_port_and_ends_with_its_input
      Dir.mktmpdir do |folder|
        page = File.join(folder, "page.html")
        File.write(page, "<p>report</p>")
        input, run = IO.pipe
        run.puts(TOKEN)
        run.close
        output = StringIO.new
        LiveLogServer.run(page, input:, output:)

        assert_match(/\A\d+\n\z/, output.string)
      end
    end
  end
end
