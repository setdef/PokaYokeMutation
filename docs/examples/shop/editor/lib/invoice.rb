# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

# An invoice of Acme's shop. Each amount is in cents.
class Invoice
  DISCOUNT_THRESHOLD = 100_00
  DISCOUNT_PERCENT = 10
  GRACE_DAYS = 7
  LATE_FEE = 5_00
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT, :GRACE_DAYS, :LATE_FEE)

  # The day by which the customer pays.
  attr_reader :due_on

  # An invoice with no line items, due on the day +due_on+.
  def initialize(due_on:)
    @due_on = due_on
    @items = []
  end

  # Adds a line item, and returns the invoice.
  def add(price, quantity: 1)
    @items << [price, quantity]
    self
  end

  # The sum of each line item's price times its quantity.
  def subtotal
    @items.sum { |price, quantity| price * quantity }
  end

  # Ten percent of the subtotal once the subtotal reaches $100, and 0 below it.
  def discount
    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
  end

  # The subtotal less the discount.
  def total
    subtotal - discount
  end

  # Whether the invoice is still unpaid after its due day, on +day+.
  def overdue?(day)
    day > due_on
  end

  # The fee for paying on +day+: $5 once a week of grace after the due day
  # has passed, and 0 until then.
  def late_fee(day)
    (day > due_on + GRACE_DAYS) ? LATE_FEE : 0
  end
end
#--
# SPDX-SnippetEnd
#++
