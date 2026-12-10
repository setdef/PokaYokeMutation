# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class StdioChannel
          def initialize(stdin, stdout)
            @stdin = stdin
            @stdout = stdout
          end

          def open
            # Binary, so that no system converts a line ending and every Content-Length stays true.
            yield(@stdin.binmode, @stdout.binmode)
          end
        end
      end
    end
  end
end
