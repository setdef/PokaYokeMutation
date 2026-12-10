# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Wording
      class SentenceList
        def initialize(items, conjunction = "and")
          @items = items
          @conjunction = conjunction
        end

        def to_s
          return @items.join(" #{@conjunction} ") if @items.size <= 2

          *others, last = @items
          "#{others.join(', ')}, #{@conjunction} #{last}"
        end
      end
    end
  end
end
