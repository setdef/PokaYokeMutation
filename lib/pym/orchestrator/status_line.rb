# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class StatusLine
      REDRAW = "\r"
      CLEAR_REST_OF_LINE = "\e[K"
      private_constant(:REDRAW, :CLEAR_REST_OF_LINE)

      def initialize(io, columns, ink)
        @io = io
        @columns = columns
        @ink = ink
        @text = nil
      end

      def show(text)
        @text = text
        @io.write("#{REDRAW}#{@ink.paint(:cyan, text[0, @columns].to_s)}#{CLEAR_REST_OF_LINE}")
      end

      def hide
        return unless @text

        @text = nil
        @io.write("#{REDRAW}#{CLEAR_REST_OF_LINE}")
      end

      def shown?
        @text ? true : false
      end

      def beside
        text = @text
        hide
        result = yield
        show(text) if text
        result
      end
    end
  end
end
