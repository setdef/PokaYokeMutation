# frozen_string_literal: true

require_relative "nonblocking_read"
require_relative "tail"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class OutputPipe
          def self.opened
            reader, writer = IO.pipe
            begin
              # @type var started: [untyped, OutputPipe]
              started = [yield(writer), new(reader.binmode)]
            rescue
              reader.close
              raise
            ensure
              # The process holds its own write end from here on, so the pipe
              # ends once the process, and whatever it handed the pipe to, has
              # ended.
              writer.close
            end
            started
          end

          def initialize(io, tail = Tail.new)
            @io = io
            @tail = tail
          end

          def tail
            @tail.to_s
          end

          def clear
            @tail = Tail.new
            nil
          end

          def outputs
            [io].compact
          end

          def io
            pipe = @io
            pipe unless pipe.closed?
          end

          def open?
            !@io.closed?
          end

          def take(ready)
            return unless open? && ready.include?(@io)

            copy
            yield unless open?
            nil
          end

          def copy
            # One read of what is there, without waiting, so one thread reads
            # many pipes, and a process that writes without pause takes no more
            # than its turn. The pipe ends once nothing holds its write end.
            chunk = NonblockingRead.call(@io)
            return if chunk == :wait_readable
            return close unless chunk

            @tail << chunk
            nil
          end

          def finish
            copy if open?
            close
          end

          def close
            @io.close
          end
        end
      end
    end
  end
end
