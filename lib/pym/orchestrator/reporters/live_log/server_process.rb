# frozen_string_literal: true

require_relative "../../process_control/child_pipes"
require_relative "../../process_control/line_queue"
require_relative "../../process_control/read_deadline"
require_relative "reaper"
require_relative "recipe"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class ServerProcess
          class Failure < StandardError
          end

          STOP = 5.0
          BEHIND = "it fell too far behind, " \
            "with #{ProcessControl::LineQueue::LIMIT / (1024 * 1024)} MiB of results waiting for it".freeze
          public_constant(:Failure)
          private_constant(:STOP, :BEHIND)

          attr_reader :port

          def self.start(page, token, recipe = Recipe::SERVER)
            pid, pipes, lines = recipe.spawn(page)
            new(pid, pipes, lines).tap { |server| server.listen(token, recipe.seconds) }
          end

          def initialize(pid, pipes, lines)
            @reaper = Reaper.new(pid)
            @pipes = pipes
            @lines = lines
            @port = 0
          end

          def pid
            @reaper.pid
          end

          def listen(token, seconds)
            @pipes.write(token)
            @port = Integer(@pipes.read(seconds).to_s, 10)
          rescue ArgumentError
            stopped("it ended before it listened")
          rescue ProcessControl::ChildPipes::DeadlinePassed
            stopped(format("it didn't listen within %<seconds>g seconds", seconds:))
          end

          def tell(line)
            @lines.add(line)
            nil
          rescue ProcessControl::LineQueue::Overflow
            abandon
            raise(Failure, BEHIND)
          end

          def stop(seconds = STOP)
            deadline = ProcessControl::ReadDeadline.new(seconds)
            handed_over(deadline) ? @reaper.within(deadline) : abandon
          end

          private def handed_over(deadline)
            @lines.drain(deadline).tap { @pipes.close }
          end

          private def abandon
            @pipes.close
            @reaper.kill
          end

          private def stopped(reason)
            stop
            raise(Failure, reason)
          end

          # @dynamic port
        end
      end
    end
  end
end
