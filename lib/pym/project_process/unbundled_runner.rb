# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    class UnbundledRunner
      def initialize(failure)
        @failure = failure
      end

      def load_poka_yokes
        raise(@failure)
      end

      def loaded_files
        raise(@failure)
      end

      def run(*, **)
        raise(@failure)
      end
    end
  end
end
