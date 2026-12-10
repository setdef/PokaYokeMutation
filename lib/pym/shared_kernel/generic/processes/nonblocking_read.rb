# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module NonblockingRead
          CHUNK = 65_536
          public_constant(:CHUNK)

          def self.call(io, bytes = CHUNK)
            io.read_nonblock(bytes, exception: false)
          rescue Errno::EINTR
            # macOS makes a read wait its turn while a writer copies into the pipe,
            # even a read that waits for no data, and a signal ends that wait. Ruby
            # handles its signals without SA_RESTART, so a child that ends (SIGCHLD)
            # interrupts the read, which read nothing and can start again.
            retry
          end
        end
      end
    end
  end
end
