# frozen_string_literal: true

module PokaYokeMutation
  module LiveLogServer
    class Head
      ENDING = "\r\n\r\n"
      LIMIT = 8192
      CHUNK = 16_384
      private_constant(:ENDING, :LIMIT, :CHUNK)

      attr_reader :deadline

      def initialize(deadline)
        @deadline = deadline
        @bytes = String.new(encoding: Encoding::BINARY)
      end

      def read(socket)
        chunk = socket.read_nonblock(CHUNK, exception: false)
        chunk.is_a?(String) ? add(chunk) : chunk
      rescue SystemCallError, IOError
        nil
      end

      private def add(chunk)
        @bytes << chunk
        found = @bytes.index(ENDING)
        return @bytes.byteslice(0, found).to_s if found

        (@bytes.bytesize > LIMIT) ? nil : :wait_readable
      end

      # @dynamic deadline
    end
  end
end
