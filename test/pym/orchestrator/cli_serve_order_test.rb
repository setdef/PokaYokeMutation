# frozen_string_literal: true

require_relative("../../support/program_files")
require "pym/orchestrator/cli"
require "pym/shared_kernel/verification/project/ruby"
require "pym/shared_kernel/verification/project/ruby_error"
require "stringio"

module PokaYokeMutation
  # What `pym serve` settles before it opens its channel: a mistake in the
  # command's environment stops it before a socket listens, because a client
  # that has connected to a server that then stops has nothing to read.
  class CLIServeOrderTest < Minitest::Test
    parallelize_me!

    include ProgramFiles

    # Stands in for a channel: records whether it was opened.
    class Channel
      def opened?
        @opened ? true : false
      end

      def open
        @opened = true
      end
    end

    # Stands in for a pipeline whose runs can't be put together.
    class Mistaken
      def served(_stderr)
        raise(SharedKernel::Verification::Project::RubyError.one_of_the_two(set: "A", unset: "B"))
      end
    end

    def test_a_mistake_in_the_environment_stops_the_server_before_its_channel_opens
      channel = Channel.new

      assert_raises(SharedKernel::Verification::Project::RubyError) { serving(Mistaken.new).call(channel, options: {}) }
      refute_predicate(channel, :opened?)
    end

    def test_a_project_ruby_that_is_no_program_stops_the_server_before_its_channel_opens
      with_paths do |paths|
        [paths.missing, paths.folder, paths.plain].each do |path|
          channel = Channel.new

          assert_raises(SharedKernel::Verification::Project::RubyError, path) { serving(assembler_on(path)).call(channel, options: {}) }
          refute_predicate(channel, :opened?, path)
        end
      end
    end

    private def assembler_on(path)
      env = { SharedKernel::Verification::Project::Ruby::PATH_VARIABLE => path, SharedKernel::Verification::Project::Ruby::VERSION_VARIABLE => "4.0.2" }
      Orchestrator::CLI::Verify::Assembler.new("/project", env:)
    end

    private def serving(pipeline)
      streams = Orchestrator::CLI::Terminal::Streams.new(Orchestrator::CLI::Terminal::Output.of(StringIO.new), Orchestrator::CLI::Terminal::Output.of(StringIO.new))
      Orchestrator::CLI::Serve::Run.new(streams:, settings: Orchestrator::CLI::Settings.new, pipeline:)
    end
  end
end
