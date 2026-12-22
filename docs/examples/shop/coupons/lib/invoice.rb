# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

# An invoice of Acme's shop: its line items, in cents, a discount once the
# subtotal reaches a threshold, a coupon, and the day it is due.
class Invoice
  DISCOUNT_THRESHOLD = 100_00
  DISCOUNT_PERCENT = 10
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT)

  attr_reader :due_on, :coupon

  # An invoice with no line items, due on +due_on+.
  def initialize(due_on:)
    @due_on = due_on
    @items = []
    @coupon = nil
  end

  # Adds a line item of +quantity+ at +price+ cents each.
  def add(price, quantity: 1)
    @items << [price, quantity]
  end

  # Takes +coupon+ off the total.
  def apply(coupon)
    @coupon = coupon
  end

  # The sum of the line items.
  def subtotal
    @items.sum { |price, quantity| price * quantity }
  end

  # What the invoice takes off a subtotal at or over the threshold.
  def discount
    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
  end

  # The subtotal less the discount, and then less the coupon.
  def total
    after_discount = subtotal - discount
    coupon ? after_discount - coupon.amount_off(after_discount) : after_discount
  end

  # Whether the invoice is past due on +today+.
  def overdue?(today)
    today > due_on
  end
end
#--
# SPDX-SnippetEnd
#++
