# frozen_string_literal: true

require "etc"
require_relative "../../shared_kernel/generic/processes/room"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class WorkerLimits
        def initialize(processors = Etc.nprocessors, max_test_runner_reuse = 1)
          @processors = processors
          @reuse = max_test_runner_reuse
        end

        attr_reader :reuse

        def ahead(window)
          # Once the red rabbit tests keep every processor busy, a process that
          # loads beside them slows them down by more than it saves. On Windows,
          # with Ruby 4.0.10 and 216 runtime red rabbits, processes started ahead
          # halved the verification at a concurrency of 1, gained nothing from 8
          # red rabbit tests at once, and, at the default concurrency, a process
          # ahead for every red rabbit test made it 6% slower.
          (@processors - window).clamp(0, window)
        end

        def room
          SharedKernel::Generic::Processes::Room.new(@reuse)
        end

        # @dynamic reuse
      end
    end
  end
end
