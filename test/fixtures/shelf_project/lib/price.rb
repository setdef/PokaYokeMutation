# frozen_string_literal: true

# A price with tax, in cents.
module Price
  def self.taxed(cents)
    cents + (cents / 10)
  end
end
