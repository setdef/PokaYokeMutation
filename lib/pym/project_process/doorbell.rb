# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    class Doorbell
      RING = "\n"
      private_constant(:RING)

      def self.taken(output)
        # The pipe leaves standard output before the project loads, so nothing that the project
        # writes there rings.
        new(output.dup.tap { output.reopen(File::NULL) })
      end

      def initialize(io)
        io.sync = true
        @io = io
      end

      def ring
        @io.write(RING)
        nil
      rescue Errno::EPIPE
        # The orchestrator has gone, and nobody is left to tell.
        nil
      end
    end
  end
end
