# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class Streams < Data.define(:stdout, :stderr)
          def flush
            stdout.flush
            stderr.flush
          end

          # @dynamic stdout, stderr
        end
      end
    end
  end
end
