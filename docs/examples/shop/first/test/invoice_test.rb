# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

require "date"
require "minitest/autorun"
require_relative "../lib/invoice"

# The poka-yokes of Invoice.
class InvoiceTest < Minitest::Test
  # Two pens at $25 and a pad at $10 come to $60.
  def test_subtotal_adds_each_price_times_its_quantity
    invoice = Invoice.new(due_on: Date.new(2026, 3, 31))
    invoice.add(25_00, quantity: 2)
    invoice.add(10_00)

    assert_equal(60_00, invoice.subtotal)
  end

  # A cent below the threshold, the total is the subtotal.
  def test_no_discount_below_the_threshold
    assert_equal(99_99, total_of(99_99))
  end

  # From the threshold on, the total is ten percent off the subtotal.
  def test_ten_percent_off_from_the_threshold
    assert_equal(180_00, total_of(200_00))
  end

  # The total of an invoice with one line item at +price+.
  private def total_of(price)
    invoice = Invoice.new(due_on: Date.new(2026, 3, 31))
    invoice.add(price)
    invoice.total
  end
end
#--
# SPDX-SnippetEnd
#++
