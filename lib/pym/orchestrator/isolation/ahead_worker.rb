# frozen_string_literal: true

require "json"
require_relative "../../shared_kernel/verification/red_rabbit_test"
require_relative "fresh_run/resting"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class AheadWorker
        STATIC = "Red rabbit %<id>p is static, so pym runs it through the poka-yokes in a fresh process that starts " \
          "with the red rabbit active. A process that starts ahead loads your code with no red rabbit active."
        private_constant(:STATIC)

        attr_reader :slot

        def self.runtime(run)
          if run.is_a?(SharedKernel::Verification::RedRabbitTest) && run.static
            raise(ArgumentError, format(STATIC, id: run.red_rabbit_id))
          end

          run
        end

        def initialize(process, slot:, room:, launch:)
          @process = process
          @slot = slot
          @room = room
          @launch = launch
        end

        def outputs
          @process.outputs
        end

        def wait(ready)
          @process.wait(ready)
        end

        def release(line)
          @room.use
          @process.release(line)
        end

        def take(ready)
          @process.take(ready)
        end

        def rung?
          @process.rung?
        end

        def reaped?
          @process.reaped?
        end

        def running?
          @process.running?
        end

        def open?
          @process.open?
        end

        def tail
          @process.tail
        end

        def ended(timer)
          @process.ended(timer)
        end

        def call(folder, slotted, recipe)
          run_path, results_path, = folder.paths(AheadWorker.runtime(slotted.run))
          # Each later release holds the paths of the files of the red rabbit test that it releases.
          FreshRun::Resting.new(folder, self, JSON.generate([run_path, results_path])) do
            @launch.call(folder, slotted, recipe)
          end
        end

        def rest
          return self if @room.free? && running?

          stop
        end

        def stop
          @process.stop
        end

        # @dynamic slot
      end
    end
  end
end
