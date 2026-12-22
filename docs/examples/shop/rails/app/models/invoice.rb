# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

# What a customer owes Acme's shop for one order: its line items, in cents, a
# discount once the subtotal reaches a threshold, and the day it is due.
class Invoice < ApplicationRecord
  DISCOUNT_THRESHOLD = 100_00
  DISCOUNT_PERCENT = 10
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT)

  has_many :line_items

  # The sum of each line item's price times its quantity.
  def subtotal
    line_items.sum { |item| item.price * item.quantity }
  end

  # What the invoice takes off a subtotal at or over the threshold.
  def discount
    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
  end

  # The subtotal less the discount.
  def total
    subtotal - discount
  end

  # Whether the invoice is past due on +today+.
  def overdue?(today)
    today > due_on
  end
end
#--
# SPDX-SnippetEnd
#++
