# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/cli"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # What the tests of the command's signal handling stand in for: the system's
  # handlers, the pipeline that the signal reaches, a terminal, and the time
  # limit of the cleanup.
  module ::SignalsRun
    SAY = "ending the verification's processes and deleting its temporary files."
    public_constant(:SAY)

    # Stands in for Signal: keeps each handler, and delivers a signal to it on
    # the thread that asks, as the system delivers one to the main thread.
    class Trapper
      attr_reader :traps

      def initialize(unsupported: [], previous: "DEFAULT")
        @traps = {}
        @unsupported = unsupported
        @previous = previous
      end

      def trap(name, handler = nil, &block)
        raise(ArgumentError, "unsupported signal 'SIG#{name}'") if @unsupported.include?(name)

        previous = @traps.fetch(name, @previous)
        @traps[name] = handler || block
        previous
      end

      def deliver(name)
        @traps[name].call(Signal.list[name])
      end
    end

    # Stands in for the pipeline: gets the first signal as it runs, cleans up in
    # an ensure that writes to standard error, and records what standard error
    # held when the cleanup began. Each signal after the first arrives during
    # the cleanup, as a second Ctrl-C does.
    class Signalled
      attr_reader :at_cleanup

      def initialize(trapper, names, stderr)
        @trapper = trapper
        @names = names
        @stderr = stderr
      end

      def call(_config, _streams, _color)
        @names.take(1).each { |name| @trapper.deliver(name) }
      ensure
        @at_cleanup = @stderr.string.dup
        @stderr.write("cleaned\n")
        @names.drop(1).each { |name| @trapper.deliver(name) }
      end
    end

    # Standard error after its reader has gone, to everything but the mark that
    # the pipeline's cleanup writes.
    class Closed < StringIO
      def puts(*)
        raise(Errno::EPIPE)
      end
    end

    # Standard error that a person watches.
    class Terminal < StringIO
      def tty?
        true
      end
    end

    # Counts how many times a signal starts the time of the cleanup.
    class Limit
      attr_reader :starts

      def initialize
        @starts = 0
      end

      def start
        @starts += 1
      end
    end

    def ended(pipeline, trapper, err)
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "test"))
        signals = Orchestrator::CLI::Terminal::Signals.new(err, trapper:, limit: Limit.new)
        status = signals.watching do |stderr|
          Orchestrator::CLI.call(["verify"], stdout: StringIO.new, stderr:, env: {}, pipeline:, root:, signals:)
        end
        [status, err.string]
      end
    end
  end
end
