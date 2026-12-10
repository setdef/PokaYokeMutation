# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class Stopping
          TELL = "Stopping (%<name>s): %<cleanup>s. %<again>s to leave the files."
          private_constant(:TELL)

          def initialize(name)
            @name = name
          end

          def telling(cleanup)
            format(TELL, name: @name, cleanup:, again:)
          end

          def exception
            (@name == "INT") ? Interrupt.new : SignalException.new(@name)
          end

          private def again
            (@name == "INT") ? "Press Ctrl-C again" : "Send #{@name} again"
          end
        end
      end
    end
  end
end
