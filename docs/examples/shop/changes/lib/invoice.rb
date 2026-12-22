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
  LineItem = Data.define(:description, :price, :quantity)
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT, :LineItem)

  # The day by which the customer pays.
  attr_reader :due_on

  # An invoice with no line items, due on the day +due_on+.
  def initialize(due_on:)
    @due_on = due_on
    @items = []
  end

  # Adds a line item, and returns the invoice.
  def add(description, price, quantity: 1)
    @items << LineItem.new(description:, price:, quantity:)
    self
  end

  # The sum of each line item's price times its quantity.
  def subtotal
    @items.sum { |item| item.price * item.quantity }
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
end
#--
# SPDX-SnippetEnd
#++
