# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Tail
          BYTES = 8192
          LINES = 20
          public_constant(:BYTES, :LINES)

          def initialize
            @bytes = String.new(encoding: Encoding::BINARY)
          end

          def <<(chunk)
            @bytes << chunk
            # Cut only once the text has grown to twice the bound, so a process
            # that writes in small pieces doesn't copy it on every write.
            @bytes = last_bytes if @bytes.bytesize > BYTES * 2
            self
          end

          def to_s
            # Bytes, because a poka-yoke can write anything to standard error.
            text = last_bytes.force_encoding(Encoding::UTF_8).scrub
            text.lines.last(LINES).join
          end

          private def last_bytes
            ((@bytes.bytesize > BYTES) ? @bytes.byteslice(-BYTES, BYTES).to_s : @bytes).dup
          end
        end
      end
    end
  end
end
