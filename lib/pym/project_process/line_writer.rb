# frozen_string_literal: true

require "English"
require_relative "../shared_kernel/protocol/json_value"

module PokaYokeMutation
  module ProjectProcess
    class LineWriter
      def initialize(io)
        # A write in sync mode reaches the pipe or the file at once, so it
        # survives the process's exit!, which flushes no buffer.
        io.sync = true
        @io = io
        @lock = Mutex.new
      end

      def conclude
        yield
        write(ended: true)
        0
      rescue StandardError, ScriptError, SystemExit
        # SystemExit too, which a poka-yoke that calls exit raises, and which
        # Minitest lets through.
        failed(_ = $ERROR_INFO)
        1
      end

      def unloaded(error)
        write(load_error: "#{error.class}: #{error}")
      end

      def unbundled(error)
        write(bundle_error: error.message)
      end

      def unsupported(error)
        write(unsupported: error.message)
      end

      private def failed(error, **detail)
        write({ error: "#{error.class}: #{error}" }.merge(detail))
      end

      private def write(message)
        # One write for each line, under a lock, so that lines from two
        # threads never mix, and a line the reader gets is whole unless the
        # process died during the write.
        line = "#{JSON.generate(SharedKernel::Protocol::JsonValue.plain(message))}\n"
        @lock.synchronize { @io.write(line) }
        nil
      rescue Errno::EPIPE
        # The reader has gone, as the orchestrator goes when it stops a
        # verification early, so nobody is left to tell.
        nil
      end
    end
  end
end
