# frozen_string_literal: true

require_relative "line"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Animated
          REDRAW = "\r"
          CLEAR_REST_OF_LINE = "\e[K"
          private_constant(:REDRAW, :CLEAR_REST_OF_LINE)

          def initialize(io, columns, ink)
            @io = io
            @columns = columns
            @ink = ink
            @drawn = false
          end

          def update(tally, elapsed)
            line = Line.new(tally, elapsed:, ink: @ink)
            @io.write("#{REDRAW}#{line.bar(@columns)}#{CLEAR_REST_OF_LINE}")
            @drawn = true
          end

          def tick(_tally, _elapsed)
            nil
          end

          def finish
            return unless @drawn

            @io.write("\n")
            @drawn = false
          end
        end
      end
    end
  end
end
