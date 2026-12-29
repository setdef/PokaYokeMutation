# frozen_string_literal: true

require_relative("cli_project")
require_relative("socket_client")
require_relative("suites_ruby")
require "json"
require "pym/orchestrator/cli"

module PokaYokeMutation
  # Runs `pym serve socket` in this process, on the loopback address and a
  # port that the system chooses, as the line on standard error says, without a
  # thread. The server listens, and writes its line, before it waits for a
  # client, and the system holds a connection that comes then until the server
  # accepts it. So the standard error that a test gives the server connects a
  # client the moment the line is written, and the client's script, which
  # writes its requests and ends what it writes, runs in that moment. The
  # server then reads the requests, answers them, ends, and leaves the answers
  # in the client's connection to be read.
  module ::ServedSocket
    PORT = /:(\d+)\./
    private_constant(:PORT)

    # Standard error that calls `on_listening` with the port that the line
    # gives, once the line has been flushed.
    class Announcing < StringIO
      def initialize(on_listening)
        super()
        @on_listening = on_listening
      end

      def flush
        super
        listening = @on_listening
        @on_listening = nil
        listening&.call(Integer(PORT.match(string)[1], 10))
      end
    end

    # The server's status, what it wrote to standard output and to standard
    # error, and the client, whose connection still holds the server's last
    # messages.
    Served = Data.define(:status, :out, :err, :client)
    public_constant(:Served)

    # The words of the command that listens on the loopback address.
    def listening_on(port = 0, *words)
      ["serve", "socket", "--port", port.to_s, "--address", SocketClient::LOOPBACK, *words]
    end

    # Runs the command with `words`, and hands the block a client
    # once the server says where it listens. The test class includes CLIProject,
    # which puts `files` in the root.
    def serving(words, files: {}, pipeline: nil, signals: nil)
      Dir.mktmpdir do |root|
        project(root, files)
        client = nil
        stderr = Announcing.new(proc { |port| yield(client = SocketClient.connect(port)) })
        stdout = StringIO.new
        settings = { stdin: StringIO.new, stdout:, stderr:, env: SuitesRuby::ENVIRONMENT, root:, pipeline: }
        settings[:signals] = signals.call(stderr) if signals
        status = Orchestrator::CLI.call(words, **settings)
        Served.new(status, stdout.string, stderr.string, client)
      end
    end
  end
end
