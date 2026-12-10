# frozen_string_literal: true

require "test_helper"

class InvoiceTest < Minitest::Test
  def test_a_total_of_100_gets_a_discount
    assert(Invoice.discounted?(100))
  end
end
