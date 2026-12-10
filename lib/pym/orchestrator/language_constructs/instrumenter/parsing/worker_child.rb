# frozen_string_literal: true

require_relative "../../../process_control/child_pipes"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          class WorkerChild
            def initialize(input, output, waiter, errors)
              @pipes = Orchestrator::ProcessControl::ChildPipes.new(input, output)
              @waiter = waiter
              @errors = errors
            end

            def write(line)
              @pipes.write(line)
            end

            def read(seconds)
              @pipes.read(seconds)
            end

            def running?
              @waiter.alive?
            end

            def last_lines
              @errors.last_lines
            end

            def halt
              kill if running?
              @waiter.join
            end

            def stop
              halt
              @pipes.close
              @errors.close
            end

            private def kill
              Process.kill(:KILL, @waiter.pid)
            rescue Errno::ESRCH
              nil
            end
          end
        end
      end
    end
  end
end
