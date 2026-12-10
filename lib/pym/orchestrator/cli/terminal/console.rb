# frozen_string_literal: true

require "io/console"
require_relative("../../log")
require_relative("../../no_status_line")
require_relative("../../reporters/ink")
require_relative("../../reporters/progress")
require_relative("../../status_line")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Terminal
        class Console
          DEFAULT_COLUMNS = 80
          private_constant(:DEFAULT_COLUMNS)

          def initialize(stream)
            @stream = stream
          end

          def progress(color)
            if @stream.tty?
              Reporters::Progress.animated(io: @stream, columns:, color:)
            else
              Reporters::Progress.logged(io: @stream, color:)
            end
          end

          def log(level, color)
            status = status(color.enabled_for?(@stream))
            @stream.shows(status)
            Log.new(@stream, level, status:)
          end

          private def status(color)
            return NoStatusLine.new unless @stream.tty?

            StatusLine.new(@stream, columns, Reporters::Ink.new(enabled: color))
          end

          private def columns
            @stream.winsize.last
          rescue NoMethodError, SystemCallError
            DEFAULT_COLUMNS
          end
        end
      end
    end
  end
end
