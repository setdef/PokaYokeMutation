# frozen_string_literal: true

require "io/console"
require_relative("../../failures/output_closed")
require_relative("../../no_status_line")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class Output
          def self.of(io)
            case io
            when Output then io
            else new(io)
            end
          end

          def initialize(io)
            @io = io
            @status = NoStatusLine.new
          end

          def shows(status)
            @status = status
          end

          def status_shown?
            @status.shown?
          end

          def hide_status
            @status.hide
          end

          def puts(*lines)
            closing { @io.puts(*lines) }
          end

          def write(text)
            closing { @io.write(text) }
          end

          def flush
            closing { @io.flush }
          end

          def binmode
            @io.binmode
            self
          end

          def tty?
            @io.tty?
          end

          def winsize
            # steep:ignore:start
            @io.winsize
            # steep:ignore:end
          end

          private def closing
            yield
          rescue Errno::EPIPE, Errno::ECONNRESET, Errno::ECONNABORTED
            # A pipe with no reader, or a connection that the other end reset or
            # aborted.
            raise(Failures::OutputClosed, "The reader of #{@io.inspect} has gone.")
          end
        end
      end
    end
  end
end
