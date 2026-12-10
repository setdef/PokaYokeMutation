# frozen_string_literal: true

require_relative("../../cleanup/limit")
require_relative("first_signal")
require_relative("output")
require_relative("stopping")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class Signals
          NAMES = %w[INT TERM HUP].freeze
          private_constant(:NAMES)

          def self.system
            new($stderr, trapper: Signal, limit: Cleanup::Limit::SYSTEM)
          end

          def initialize(stderr, trapper:, limit:)
            @stderr = Terminal::Output.of(stderr)
            @trapper = trapper
            @first = FirstSignal.new(@stderr, limit)
          end

          def cleaning_up(cleanup)
            @first.cleaning_up(cleanup)
          end

          def stop(name)
            heard(name, Thread.current)
          end

          def watching
            previous = handled(Thread.current)
            begin
              yield(@stderr)
            ensure
              previous.each { |name, handler| @trapper.trap(name, handler || "DEFAULT") }
            end
          end

          private def handled(thread)
            # @type var previous: Hash[String, Signal::trap_command]
            previous = {}
            NAMES.each { |name| handle(name, thread, previous) }
            previous
          end

          private def handle(name, thread, previous)
            previous[name] = @trapper.trap(name) { heard(name, thread) }
          rescue ArgumentError
            # Signal.trap raises for a signal that the system lacks, as Windows may lack HUP, and
            # such a signal needs no handler.
            nil
          end

          private def heard(name, thread)
            stopping = Stopping.new(name)
            @first.heard(stopping)
            thread.raise(stopping.exception)
          end
        end
      end
    end
  end
end
