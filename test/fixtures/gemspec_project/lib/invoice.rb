# frozen_string_literal: true

require "invoice/version"

module Invoice
  def self.discounted?(total)
    total >= 100
  end
end
