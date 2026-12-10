# frozen_string_literal: true

require_relative "../shared_kernel/generic/escaping"
require_relative "no_status_line"

module PokaYokeMutation
  module Orchestrator
    class Log
      LEVELS = %w[trace debug info warn error fatal off].freeze
      DEFAULT = "info"
      public_constant(:LEVELS, :DEFAULT)

      def initialize(stream, level = DEFAULT, status: NoStatusLine.new)
        @stream = stream
        @least = rank(level)
        @status = status
      end

      def puts(line)
        @status.beside { @stream.puts(SharedKernel::Generic::Escaping.lines(line)) }
      end

      def show_status(text)
        @status.show(text)
      end

      def working(text)
        show_status(text)
        result = yield
        @status.hide
        result
      end

      def hide_status
        @status.hide
      end

      def warn(line)
        write("warn", line)
      end

      def info(line)
        write("info", line)
      end

      private def write(level, line)
        puts(line) if rank(level) >= @least
      end

      private def rank(level)
        LEVELS.index(level) || raise(ArgumentError, "#{level.inspect} isn't a log level")
      end
    end
  end
end
