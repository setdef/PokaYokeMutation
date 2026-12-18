# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Room
          def initialize(limit, &rest)
            @left = limit.zero? ? Float::INFINITY : limit
            @rest = rest
          end

          def use
            @left -= 1
            nil
          end

          def free?
            @left.positive?
          end

          def rest(worker)
            @rest&.call(worker)
            nil
          end
        end
      end
    end
  end
end
