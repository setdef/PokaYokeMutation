# frozen_string_literal: true

require_relative("../../failures/raised")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class FirstSignal
          def initialize(stderr, limit)
            @stderr = stderr
            @limit = limit
            @told = false
            @cleanup = nil
          end

          def cleaning_up(cleanup)
            @cleanup = cleanup
          end

          def heard(stopping)
            return if @told

            @told = true
            # The cleanup's time limit starts before the line, which a slow terminal can hold up.
            @limit.start
            # A line that can't be written, as to a standard error with no reader, mustn't change
            # how the command stops.
            Failures::Raised.by { line(stopping) }
          end

          private def line(stopping)
            # A command with nothing to clean up has nothing to announce, but the line that later
            # says the command stopped still needs a line of its own.
            cleanup = @cleanup
            return @stderr.write(fresh_line) unless cleanup

            @stderr.puts("#{fresh_line}#{stopping.telling(cleanup)}")
          end

          private def fresh_line
            # A terminal can show a progress bar with no line break yet, and the echo of the Ctrl-C,
            # so the line starts on a new line. A status line is erased instead, and the line takes
            # its place.
            return "" unless @stderr.tty?

            shown = @stderr.status_shown?
            @stderr.hide_status
            shown ? "" : "\n"
          end
        end
      end
    end
  end
end
