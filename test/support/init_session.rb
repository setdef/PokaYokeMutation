# frozen_string_literal: true

require_relative("cli_project")
require_relative("kdl_files")
require_relative("stand_in_terminal")

module PokaYokeMutation
  # Runs `pym init` in a project folder with a stand-in for a terminal that
  # gives the answers, and records what came of it.
  module ::InitSession
    include CLIProject
    include ::KdlFiles

    # The status, the two streams, the files that the root held, and the
    # terminal, of one run of the command.
    Session = Data.define(:status, :out, :err, :files, :terminal)

    FILE = ".config/pym/config.kdl"
    RUNNER = "Test runner (minitest or rspec) [minitest]: "
    REPORTERS = "Reporters, separated by commas (clear-text, progress, json, html, dashboard) " \
      "[clear-text,progress,html]: "
    ENDED = "The input ended before every question had an answer, so nothing was written.\n"
    UNKNOWN_RUNNER = %(pym has no test runner named "cucumber". ) +
      %(The test-runner option takes "minitest" and "rspec".\n)
    public_constant(:Session, :FILE, :RUNNER, :REPORTERS, :ENDED, :UNKNOWN_RUNNER)

    # Runs the command with the words in `argv`, and the answers one after
    # another, in a project that holds what `files` says, as `pym` takes it.
    # `meanwhile`, when given, is called with the root and the number of each
    # question before its answer comes.
    def asking(*answers, argv: %w[init], files: {}, meanwhile: nil)
      Dir.mktmpdir do |root|
        project(root, files)
        terminal = StandInTerminal.new(*answers) { |nth| meanwhile&.call(root, nth) }
        out = StringIO.new
        err = StringIO.new
        status = Orchestrator::CLI.call(argv, stdin: terminal, stdout: out, stderr: err, env: {}, root:)
        Session.new(status, out.string, err.string, held(root), terminal)
      end
    end

    # The options that the file of the session holds, named as symbols.
    def written(session)
      options_of(session.files[FILE])
    end
  end
end
