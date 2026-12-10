# frozen_string_literal: true

require_relative "../../../shared_kernel/protocol/packing"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Forks
        class Child
          attr_reader :path

          def initialize(path)
            @path = path
          end

          def drain(_buckets)
            nil
          end

          def recorded(ids, bucket)
            write("#{bucket} #{ids.join(' ')}\n")
          end

          def load_began(path)
            write("load #{SharedKernel::Protocol::Packing.pack(path)} #{path.encoding.name}\n")
          end

          private def write(line)
            # Each line goes to the file as it is recorded, because a forked
            # child can end with exit!, which flushes no buffer. Appending keeps
            # the lines of a child and of its own child whole.
            File.open(@path, "ab") { |file| file.write(line) }
            nil
          end

          # @dynamic path
        end
      end
    end
  end
end
