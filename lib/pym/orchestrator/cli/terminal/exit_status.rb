# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/escaping")
require_relative("../../../shared_kernel/generic/plain_failure")
require_relative("../../failures/bug_report")
require_relative("../../failures/output_closed")
require_relative("../../failures/raised")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class ExitStatus
          SIGNALLED = 128
          SIGPIPE = 13
          CLOSED = SIGPIPE + SIGNALLED
          private_constant(:SIGNALLED, :SIGPIPE, :CLOSED)

          def initialize(stderr)
            @stderr = stderr
          end

          def guard
            status = 0
            error = Failures::Raised.by { status = yield }
            error ? failed(error) : status
          end

          private def failed(error)
            reported(error)
          rescue Failures::OutputClosed
            # A standard error with no reader ends the command as a standard output with no reader
            # does, with SIGPIPE's status, whichever stream the command was writing. The number is
            # spelled out because Windows has no SIGPIPE to ask for.
            CLOSED
          end

          private def reported(error)
            case error
            when SharedKernel::Generic::PlainFailure then report(error.to_s)
            when SignalException then stopped(error.signo)
            when SystemExit then error.status
            when Failures::OutputClosed then CLOSED
            else bug(error)
            end
          end

          private def stopped(signo)
            # The status reports the signal even when the line that says so can't be written.
            Failures::Raised.by { write("Stopped by #{Signal.signame(signo)}.") }
            signo + SIGNALLED
          end

          private def bug(error)
            # After an out-of-memory error, the full report may find no memory or no stream that
            # takes it, so the one-line summary is the second try.
            report = Failures::BugReport.new(error)
            write(report) && write(report.summary)
            2
          end

          private def report(message, status = 2)
            write(message)
            status
          end

          private def write(message)
            unwritten = Failures::Raised.by { @stderr.puts(SharedKernel::Generic::Escaping.lines(message)) }
            raise(unwritten) if unwritten.is_a?(Failures::OutputClosed)

            unwritten
          end
        end
      end
    end
  end
end
