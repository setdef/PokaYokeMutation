# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/exited"
require_relative "line_writer"

module PokaYokeMutation
  module ProjectProcess
    class Relay < LineWriter
      def self.parse(line)
        JSON.parse(line)
      rescue JSON::ParserError
        # Null, which the orchestrator reads as the end of what it can trust
        # in the child's messages.
        nil
      end

      def ready
        write(ready: true)
      end

      def message(run, line)
        write(run.relay_key.merge(message: Relay.parse(line)))
      end

      def exited(run, ending)
        write(run.relay_key.merge(exited: SharedKernel::Protocol::RunMessages::Exited.of(ending)))
      end

      private def failed(error, **)
        # The parent's own error is the one line with no relay key, and the
        # orchestrator raises it as its own, so it needs the backtrace.
        super(error, backtrace: Array(error.backtrace))
      end
    end
  end
end
