# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Wording
      class Quantity
        def initialize(count, noun)
          @count = count
          @noun = noun
        end

        def to_s
          "#{@count} #{@noun}#{'s' unless @count == 1}"
        end
      end
    end
  end
end
