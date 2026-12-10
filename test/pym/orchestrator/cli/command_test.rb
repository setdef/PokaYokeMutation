# frozen_string_literal: true

require "stringio"
require_relative("../../../test_helper")
require "pym/orchestrator/cli"
require "pym/orchestrator/cli/command"
require "pym/orchestrator/cli/information"
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks what a command does when its own code doesn't say what its words do.
  class CLICommandTest < Minitest::Test
    CLI = Orchestrator::CLI
    private_constant(:CLI)

    parallelize_me!

    def test_a_command_that_doesnt_say_what_its_words_do_refuses_them
      streams = CLI::Terminal::Streams.new(*Array.new(2) { CLI::Terminal::Output.of(StringIO.new) })
      information = CLI::Information.new(streams, CLI::Usage::CommandFlags)
      command = CLI::Command.new(flags: CLI::Usage::CommandFlags.verify, information:)

      error = assert_raises(NotImplementedError) { command.call(%w[word]) }
      assert_equal("PokaYokeMutation::Orchestrator::CLI::Command has to say what its words do.", error.message)
    end
  end
end
