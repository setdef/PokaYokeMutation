# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ReleasePipe
        LINE = "\n"
        private_constant(:LINE)

        def self.opened
          reader, writer = IO.pipe
          begin
            # @type var started: [untyped, ReleasePipe]
            started = [yield(reader), new(writer)]
          rescue
            writer.close
            raise
          ensure
            # The process holds its own read end from here on, so the pipe
            # ends for it once this end closes.
            reader.close
          end
          started
        end

        def initialize(io)
          @io = io
        end

        def start
          write
        end

        def hand(line)
          write("#{line}#{LINE}")
        end

        def release
          write
        ensure
          close
        end

        def close
          @io.close
        end

        private def write(line = LINE)
          @io.write(line)
          nil
        rescue SystemCallError
          # A process that has ended, as one whose poka-yokes failed to load has, reads
          # nothing, and the result comes from how the process ended.
          nil
        end
      end
    end
  end
end
