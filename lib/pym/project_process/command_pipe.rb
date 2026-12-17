# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module CommandPipe
      def self.opened
        reader, writer = IO.pipe
        begin
          # @type var started: untyped
          started = yield(reader)
        rescue
          writer.close
          raise
        ensure
          # The process that the block started holds its own read end from here on.
          reader.close
        end
        [started, writer]
      end
    end
  end
end
