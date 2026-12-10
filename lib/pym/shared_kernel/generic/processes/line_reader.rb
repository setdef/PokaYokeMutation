# frozen_string_literal: true

require_relative "nonblocking_read"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class LineReader
          attr_reader :io

          def initialize(io)
            @io = io
            @pending = +""
          end

          def read(&)
            # What is there now, without waiting, so one thread can read many
            # pipes as select finds them ready.
            chunk = NonblockingRead.call(@io)
            return :idle if chunk == :wait_readable
            return :closed unless chunk

            add(chunk, &)
            :more
          end

          def open_io
            io = @io
            io unless io.closed?
          end

          def finish(&)
            # What is there, without waiting for more: a process that its poka-yokes
            # started can hold the pipe open after the process ended.
            nil while open_io && read(&) == :more
            close
          end

          def close
            @io.close
          end

          private def add(chunk)
            # A line arrives in pieces, so the start of one waits for its end.
            @pending << chunk
            while (stop = @pending.index("\n"))
              yield(@pending.slice!(0..stop).to_s)
            end
          end

          # @dynamic io
        end
      end
    end
  end
end
