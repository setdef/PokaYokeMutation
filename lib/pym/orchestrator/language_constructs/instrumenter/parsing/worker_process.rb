# frozen_string_literal: true

require_relative "../../../../shared_kernel/protocol/parse_reply"
require_relative "../../../process_control/child_pipes"
require_relative "../error"
require_relative "limit"
require_relative "request"
require_relative "worker_child"
require_relative "worker_stderr"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          class WorkerProcess
            def self.start(command)
              errors = WorkerStderr.open
              input, output, waiter = errors.popen(command)
              new(input, output, waiter, errors)
            end

            def initialize(input, output, waiter, errors)
              @child = WorkerChild.new(input, output, waiter, errors)
              @limit = Limit::FLOOR
            end

            def give(source, seconds)
              @limit = seconds
              @child.write(Request.source(source))
            end

            def ask(plains)
              return if @child.write(Request.plains(plains))

              raise(failure(plains, nil))
            end

            def verdicts(plains)
              reply = finished(@child.read(@limit))
              SharedKernel::Protocol::ParseReply.read(reply.to_s, plains.size)
            rescue ArgumentError
              raise(failure(plains, reply))
            rescue Orchestrator::ProcessControl::ChildPipes::DeadlinePassed
              raise(silence(plains))
            end

            def running?
              @child.running?
            end

            def stop
              @child.stop
            end

            private def finished(line)
              line if line&.end_with?("\n")
            end

            private def failure(plains, reply)
              stopped(plains) { |red_rabbits, errors| Error.parse_worker(red_rabbits, reply, errors) }
            end

            private def silence(plains)
              stopped(plains) { |red_rabbits, errors| Error.parse_worker_silent(red_rabbits, @limit, errors) }
            end

            private def stopped(plains)
              @child.halt
              error = yield(plains.map(&:red_rabbit), @child.last_lines)
              @child.stop
              error
            end
          end
        end
      end
    end
  end
end
