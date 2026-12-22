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
  # An invoice due on the last day of 2026.
  def setup
    @invoice = Invoice.new(due_on: Date.new(2026, 12, 31))
  end

  # Three pens at $5 and a pad at $10 come to $25.
  def test_the_subtotal_adds_each_price_times_its_quantity
    assert_equal(25_00, @invoice.add(5_00, quantity: 3).add(10_00).subtotal)
  end

  # A cent below the threshold, the total is the subtotal.
  def test_a_subtotal_below_the_threshold_gets_no_discount
    assert_equal(99_99, @invoice.add(99_99).total)
  end

  # At the threshold, the discount starts.
  def test_a_subtotal_at_the_threshold_gets_ten_percent_off
    assert_equal(90_00, @invoice.add(100_00).total)
  end

  # The day after the due day, the invoice is overdue.
  def test_an_invoice_is_overdue_the_day_after_it_is_due
    assert(@invoice.overdue?(Date.new(2027, 1, 1)))
  end

  # On the due day itself, it isn't.
  def test_an_invoice_is_not_overdue_on_the_day_it_is_due
    refute(@invoice.overdue?(Date.new(2026, 12, 31)))
  end

  # Paid on the due day, the invoice has no late fee.
  def test_no_late_fee_on_the_day_it_is_due
    assert_equal(0, @invoice.late_fee(Date.new(2026, 12, 31)))
  end

  # Paid after the week of grace, it has a late fee of $5.
  def test_a_late_fee_after_the_week_of_grace
    assert_equal(5_00, @invoice.late_fee(Date.new(2027, 1, 8)))
  end
end
#--
# SPDX-SnippetEnd
#++
