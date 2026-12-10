# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class NoStatusLine
      def show(_text)
        nil
      end

      def hide
        nil
      end

      def shown?
        false
      end

      def beside
        yield
      end
    end
  end
end
