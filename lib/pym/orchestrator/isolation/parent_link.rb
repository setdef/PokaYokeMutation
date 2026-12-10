# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/line_reader"
require_relative "../../shared_kernel/generic/processes/pulse"
require_relative "backlog"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentLink
        attr_reader :pipes

        def initialize(pipes)
          @pipes = pipes
          @backlog = Backlog.new(pipes.commands)
          @lines = SharedKernel::Generic::Processes::LineReader.new(pipes.results)
          @received = []
        end

        def give(line)
          @backlog.push(line)
        end

        def next_line(pulse = SharedKernel::Generic::Processes::Pulse.silent)
          nil until @received.any? || exchange(pulse) == :closed
          @received.shift
        end

        private def exchange(pulse)
          # The parent reads no red rabbit test while it waits to write a line, so they are written
          # without blocking, as much at a time as the pipe takes, and the parent's lines are read in
          # between. A write that blocked would block for good once both pipes were full. The wait
          # ends when the pulse is due, so that the time the parent takes to write is time that passes.
          IO.select([@pipes.results], @backlog.pipes, nil, pulse.wake_in)
          pulse.beat_if_due
          @backlog.flush
          @lines.read { |line| @received << line }
        end

        # @dynamic pipes
      end
    end
  end
end
