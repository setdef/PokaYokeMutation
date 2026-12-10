# frozen_string_literal: true

require_relative "parent_only"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Lifeline
          def initialize(process = Process)
            @process = process
            @owner = nil
            @reader = nil
            @writer = nil
          end

          def end_to_watch
            reader = @reader
            return reader if reader && @owner == @process.pid

            open
          end

          private def open
            # A forked child has a life of its own to watch. The hook has closed
            # the write end it inherited, and the read end it inherited watches
            # its parent.
            @reader&.close
            reader, writer = IO.pipe
            # Nothing writes to it, so it ends only once no process holds it:
            # when this process ends, because no program it runs and no process
            # it forks keeps it.
            @writer = ParentOnly.keep(writer)
            @owner = @process.pid
            @reader = reader
          end
        end
      end
    end
  end
end
