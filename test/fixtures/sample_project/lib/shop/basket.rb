# frozen_string_literal: true

module Shop
  # The total adds up in an instance variable, inside a method, so the red
  # rabbit that subtracts each price runs through the poka-yoke that checks
  # the total, and that poka-yoke rejects it.
  class Basket
    def initialize
      @total = 0
    end

    def add(price)
      @total += price
    end
  end
end
