# frozen_string_literal: true

module PokaYokeMutation
  module LiveLogServer
    class Backlog
      LIMIT = 64 * 1024 * 1024
      private_constant(:LIMIT)

      def initialize
        @bytes = String.new(encoding: Encoding::BINARY)
      end

      def add(bytes)
        @bytes << bytes
        nil
      end

      def over?
        @bytes.bytesize > LIMIT
      end

      def write_to(socket)
        written = socket.write_nonblock(@bytes, exception: false)
        @bytes.slice!(0, written) if written.is_a?(Integer)
        nil
      end

      def empty?
        @bytes.empty?
      end
    end
  end
end
