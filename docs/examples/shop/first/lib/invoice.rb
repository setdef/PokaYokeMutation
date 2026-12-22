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
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT)

  # An invoice with no line items, due on the day +due_on+.
  def initialize(due_on:)
    @due_on = due_on
    @items = []
  end

  # Adds a line item of +quantity+ at +price+ each.
  def add(price, quantity: 1)
    @items << [price, quantity]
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

  # Whether +today+ is past the day the invoice is due.
  def overdue?(today)
    today > @due_on
  end
end
#--
# SPDX-SnippetEnd
#++
