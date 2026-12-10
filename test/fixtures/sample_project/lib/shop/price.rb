# frozen_string_literal: true

module Shop
  # A poka-yoke checks the total, so it rejects the red rabbit that subtracts
  # the tax. No poka-yoke checks the age of 65 itself, so the red rabbit that
  # reads `>` for `>=` is falsely accepted.
  module Price
    def self.total(price, tax)
      price + tax
    end

    def self.senior?(age)
      age >= 65
    end
  end
end
