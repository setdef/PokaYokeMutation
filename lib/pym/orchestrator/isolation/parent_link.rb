# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/line_reader"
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

        def next_line
          nil until @received.any? || exchange == :closed
          @received.shift
        end

        private def exchange
          # The parent reads no red rabbit test while it waits to write a line, so they are written
          # without blocking, as much at a time as the pipe takes, and the parent's lines are read in
          # between. A write that blocked would block for good once both pipes were full.
          IO.select([@pipes.results], @backlog.pipes)
          @backlog.flush
          @lines.read { |line| @received << line }
        end

        # @dynamic pipes
      end
    end
  end
end
