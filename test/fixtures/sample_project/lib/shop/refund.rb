# frozen_string_literal: true

module Shop
  # No poka-yoke calls it, so its red rabbits have no controls.
  module Refund
    def self.of(price)
      price * 2
    end
  end
end
