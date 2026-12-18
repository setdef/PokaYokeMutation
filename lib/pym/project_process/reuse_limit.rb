# frozen_string_literal: true

require_relative "runtime/counting"
require_relative "runtime/recording"

module PokaYokeMutation
  module ProjectProcess
    class ReuseLimit < Data.define(:limit)
      def self.parse(text)
        new(limit: Integer(text, 10))
      end

      def holder
        # A worker that runs one red rabbit test ends with it, so only workers that run more need
        # the hit limit, and the green rabbit test's counts that it comes from.
        (limit == 1) ? Runtime::Recording : Runtime::Counting
      end

      # @dynamic limit
    end
  end
end
