# frozen_string_literal: true

require_relative("../../support/served_socket")
require_relative("../../support/signals_run")
require "pym/orchestrator/events"

module PokaYokeMutation
  # Checks what a client that connects to `pym serve socket` gets: the
  # answers that standard input would have given, a line that says who can
  # connect, one client, and the server's end when the connection ends.
  class CLIServeSocketSessionTest < Minitest::Test
    parallelize_me!

    include CLIProject
    include ServedSocket
    include TestAddresses

    FILES = { "lib/cart.rb": "def total(a, b) = a + b\n", "lib/tax.rb": "RATE = 2 * 3\n" }.freeze
    # The requests, by their ids: configure, discover of one file, a request
    # that the server refuses, and a method that it hasn't.
    REQUESTS = [
      ["configure", {}],
      ["discover", { files: [{ path: "lib/cart.rb" }] }],
      ["discover", { files: "lib" }],
      ["reconfigure", {}],
    ].freeze
    # Stands in for the system's signals, which no test stops the process with.
    STAND_IN = lambda do |stderr|
      Orchestrator::CLI::Terminal::Signals.new(stderr, trapper: SignalsRun::Trapper.new, limit: SignalsRun::Limit.new)
    end
    private_constant(:FILES, :REQUESTS, :STAND_IN)

    # Stands in for the runs: calls its block, as a verification goes on, and
    # then tells the reporters that the files were read, as `pym` does before
    # the green rabbit test.
    class Runs
      def initialize(&during)
        @during = during
      end

      def verify(_config, _target, reporters)
        @during.call
        reporters.each { |reporter| reporter.call(Orchestrator::Events::SourcesRead.new(texts: {})) }
      end
    end

    # Stands in for the pipeline that the runs come from.
    Verification = Data.define(:runs) do
      def served(_stderr)
        runs
      end
    end
    private_constant(:Runs, :Verification)

    def frame(id, name, params)
      text = JSON.generate({ jsonrpc: "2.0", id:, method: name, params: })
      "Content-Length: #{text.bytesize}\r\n\r\n#{text}"
    end

    def over_stdin
      frames = REQUESTS.each_with_index.map do |(name, params), index|
        frame(index + 1, name, params)
      end
      input = frames.join
      given = { files: FILES, env: SuitesRuby::ENVIRONMENT, pipeline: nil }
      outcome = pym("serve", "stdio", **given, stdin: StringIO.new(input.b))
      texts = outcome.out.split(/Content-Length: \d+\r\n\r\n/)
      texts.shift
      texts.map { |text| JSON.parse(text, symbolize_names: true) }
    end

    def over_the_socket
      served = serving(listening_on, files: FILES) do |client|
        REQUESTS.each { |name, params| client.request(name, **params) }
        client.hang_up
      end
      [served.client.rest, served]
    end

    def test_a_client_over_the_socket_gets_the_answers_that_standard_input_gets
      answers, served = over_the_socket

      assert_equal([over_stdin, 0, ""], [answers, served.status, served.out], served.err)
    end

    def test_the_line_on_standard_error_gives_the_address_and_port_and_says_who_can_connect
      served = serving(listening_on, &:hang_up)

      assert_match(
        /\AListening on #{Regexp.escape(LOOPBACK)}:\d+\. Any user of this computer can connect\. The first connection \
is served, and the server ends when it does\.\n\z/o,
        served.err
      )
    end

    def test_the_line_comes_whatever_the_log_level_holds
      served = serving(listening_on(0, "--", "--log-level", "off"), &:hang_up)

      assert_equal(["Listening on #{LOOPBACK}:", 0], [served.err[/\A.*:/], served.status])
    end

    def test_the_end_of_the_clients_input_between_requests_ends_the_server_with_status_zero
      served = serving(listening_on) do |client|
        client.request("configure")
        client.hang_up
      end

      assert_equal([0, [{ jsonrpc: "2.0", id: 1, result: { version: "0.4.0" } }]], [served.status, served.client.rest])
    end

    def test_the_end_of_the_connection_during_a_run_stops_it_as_term_does_and_ends_the_server
      served = serving(listening_on, pipeline: Verification.new(Runs.new { nil }), signals: STAND_IN) do |client|
        client.request("mutationTest")
        client.hang_up
      end

      assert_equal(
        [143, true],
        [served.status, served.err.include?("Stopping (TERM): ending the verification of a request")]
      )
    end

    # The run ends with status 143, as the end of the connection that follows
    # the request stops it.
    def test_the_server_serves_one_client_and_refuses_a_connection_while_it_serves_it
      refused = []
      port = nil
      pipeline = Verification.new(Runs.new { refused << attempt(port) })
      served = serving(listening_on, pipeline:, signals: STAND_IN) do |client|
        port = client.port
        client.request("mutationTest")
        client.hang_up
      end

      assert_equal([[Errno::ECONNREFUSED], 143], [refused, served.status], served.err)
    end

    def test_a_connection_that_breaks_ends_the_server_as_one_that_closes_does
      served = serving(listening_on, &:break_connection)

      assert_equal(0, served.status, served.err)
    end

    private def attempt(port)
      SocketClient.connect(port).close
    rescue SystemCallError => e
      e.class
    end
  end
end
