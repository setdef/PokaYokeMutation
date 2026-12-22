# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

require "date"
require "minitest/autorun"
require_relative "../lib/coupon"
require_relative "../lib/invoice"

# The poka-yokes of Invoice.
class InvoiceTest < Minitest::Test
  # An invoice due on March 31, 2026.
  def setup
    @invoice = Invoice.new(due_on: Date.new(2026, 3, 31))
  end

  # The subtotal adds each line item's price times its quantity.
  def test_subtotal_adds_each_line_item
    @invoice.add(25_00, quantity: 2)
    @invoice.add(10_00)

    assert_equal(60_00, @invoice.subtotal)
  end

  # A subtotal under the threshold gets no discount.
  def test_no_discount_below_the_threshold
    @invoice.add(99_99)

    assert_equal(99_99, @invoice.total)
  end

  # A subtotal of exactly the threshold gets the discount.
  def test_discount_at_the_threshold
    @invoice.add(100_00)

    assert_equal(90_00, @invoice.total)
  end

  # The coupon takes its percentage off what is left after the discount.
  def test_coupon_comes_off_after_the_discount
    @invoice.add(200_00)
    @invoice.apply(Coupon.new("SPRING", 25))

    assert_equal(135_00, @invoice.total)
  end

  # The day after the invoice is due, it is overdue.
  def test_overdue_after_the_day_it_is_due
    assert(@invoice.overdue?(Date.new(2026, 4, 1)))
  end

  # On the day the invoice is due, it isn't overdue yet.
  def test_not_overdue_on_the_day_it_is_due
    refute(@invoice.overdue?(Date.new(2026, 3, 31)))
  end
end
#--
# SPDX-SnippetEnd
#++
