# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

require "test_helper"

# The poka-yokes of an invoice's amounts and its due day.
class InvoiceTest < ActiveSupport::TestCase
  # The invoice due on the last day of 2026, with one line item at each of
  # +prices+.
  def invoice(*prices)
    invoices(:december).tap do |invoice|
      prices.each { |price| invoice.line_items.create!(description: "Widget", price:) }
    end
  end

  test "the subtotal adds each price times its quantity" do
    shirts = invoice
    shirts.line_items.create!(description: "Shirt", price: 25_00, quantity: 2)
    shirts.line_items.create!(description: "Socks", price: 10_00)

    assert_equal(60_00, shirts.subtotal)
  end

  test "a subtotal below the threshold gets no discount" do
    assert_equal(0, invoice(40_00, 20_00).discount)
  end

  test "a subtotal over the threshold gets ten percent off" do
    assert_equal(15_00, invoice(100_00, 50_00).discount)
  end

  test "the total takes the discount off the subtotal" do
    assert_equal(135_00, invoice(100_00, 50_00).total)
  end

  test "an invoice is overdue the day after it is due" do
    assert(invoice.overdue?(Date.new(2027, 1, 1)))
  end

  test "an invoice isn't overdue on the day it is due" do
    assert_not(invoice.overdue?(Date.new(2026, 12, 31)))
  end
end
#--
# SPDX-SnippetEnd
#++
