# frozen_string_literal: true

require_relative("../../support/cli_project")
require "socket"
require_relative("../../support/test_addresses")

module PokaYokeMutation
  # Checks the words that `pym serve socket` takes, and what it says when
  # it can't open its socket. None of these tests listens: a command that
  # refuses its words never reaches the socket, and a socket that can't open
  # is the point of the test.
  class CLIServeSocketTest < Minitest::Test
    parallelize_me!

    include CLIProject

    include TestAddresses

    # Stands in for the channels: gives back the address and port that the
    # command asks for, as the socket channel.
    class Channels < Orchestrator::CLI::Serve::Channels
      def socket(address, port)
        [address, port]
      end
    end

    # Stands in for the server: records the channel and the options it is given.
    class Serving
      attr_reader :channel, :options

      def call(channel, options:)
        @channel = channel
        @options = options
        0
      end
    end

    def serve(*words)
      pym("serve", "socket", *words)
    end

    def serving(*words)
      streams = Orchestrator::CLI::Terminal::Streams.new(Orchestrator::CLI::Terminal::Output.new(StringIO.new), Orchestrator::CLI::Terminal::Output.new(StringIO.new))
      information = Orchestrator::CLI::Information.new(streams, Orchestrator::CLI::Usage::CommandFlags)
      serving = Serving.new
      channels = Channels.new(stdin: StringIO.new, streams:)
      signals = Orchestrator::CLI::Terminal::Signals.system
      command = Orchestrator::CLI::Serve::Command.new(serve: serving, channels:, information:, signals:, flags: Orchestrator::CLI::Usage::CommandFlags)
      [command.call(["socket", *words]), serving.channel, serving.options]
    end

    def test_the_address_is_localhost_unless_a_flag_gives_another
      assert_equal(
        [[0, ["localhost", 4242], {}], [0, [NOT_HERE, 0], {}]],
        [serving("--port", "4242"), serving("--port=0", "--address", NOT_HERE)]
      )
    end

    def test_the_highest_port_is_a_port
      assert_equal([0, ["localhost", 65_535], {}], serving("--port", "65535"))
    end

    def test_an_address_of_the_second_kind_may_have_the_brackets_that_the_line_gives_it
      assert_equal([0, [IPV6_LOOPBACK, 0], {}], serving("--port", "0", "--address", "[#{IPV6_LOOPBACK}]"))
    end

    def test_brackets_around_nothing_are_an_empty_address
      outcome = serve("--port", "0", "--address", "[]")

      assert_equal(
        [2, true],
        [outcome.status, outcome.err.start_with?("The flag --address takes a host name or an address.")]
      )
    end

    def test_the_options_after_the_separator_go_to_the_server_with_the_channel
      served = serving("--port", "4242", "--", "--concurrency", "2")

      assert_equal([0, ["localhost", 4242], { concurrency: 2 }.transform_keys(&:to_s)], served)
    end

    def test_a_missing_port_is_a_mistake_in_the_command_line
      outcome = serve

      assert_equal([2, true], [outcome.status, outcome.err.start_with?("pym serve socket needs --port, the port")])
    end

    def test_a_port_that_isnt_a_whole_number_from_0_to_65535_is_a_mistake
      ["abc", "-1", "65536", "4242.5", "1e3", ""].each do |port|
        outcome = serve("--port", port)

        assert_equal(
          [2, true],
          [outcome.status, outcome.err.start_with?("The flag --port takes a whole number from 0 to 65535.")],
          port.inspect
        )
      end
    end

    def test_a_port_flag_with_no_value_is_a_mistake
      outcome = serve("--port")

      assert_equal([2, true], [outcome.status, outcome.err.start_with?("The flag --port needs a value.")])
    end

    def test_an_empty_address_is_a_mistake_because_the_system_would_listen_on_every_address
      outcome = serve("--port", "0", "--address", "")

      assert_equal(
        [2, true],
        [outcome.status, outcome.err.start_with?("The flag --address takes a host name or an address.")]
      )
    end

    def test_config_file_after_the_separator_is_a_mistake_before_anything_listens
      outcome = serve("--port", "0", "--", "--config-file", "stryker.config.json")

      assert_equal([2, true], [outcome.status, outcome.err.include?("configFilePath")])
    end

    def test_a_run_flag_that_doesnt_exist_is_a_mistake_before_anything_listens
      outcome = serve("--port", "0", "--", "--concurency", "2")

      assert_equal(
        [2, true],
        [outcome.status, outcome.err.start_with?("Unknown flag --concurency. Did you mean --concurrency?")]
      )
    end

    def test_a_port_that_another_program_listens_on_stops_the_command_with_status_2_and_says_so
      TCPServer.open(LOOPBACK, 0) do |held|
        port = held.addr[1]
        outcome = serve("--port", port.to_s, "--address", LOOPBACK)

        assert_equal(
          [2, "", "Port #{port} on #{LOOPBACK} is in use. Give a port that no other program listens on.\n"],
          [outcome.status, outcome.out, outcome.err]
        )
      end
    end

    def test_an_address_that_isnt_the_computers_stops_the_command_with_status_2_and_says_why
      outcome = serve("--port", "0", "--address", NOT_HERE)

      assert_equal(
        [2, "", true],
        [outcome.status, outcome.out, outcome.err.start_with?("Can't listen on #{NOT_HERE}, port 0: ")]
      )
    end
  end
end
