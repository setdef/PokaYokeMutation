# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

# A coupon that takes a percentage off an invoice.
class Coupon
  attr_reader :code, :percent

  # The coupon that +text+ writes as CODE:PERCENT, as the old shop wrote
  # coupons.
  def self.parse(text)
    code, percent = text.strip.split(":", 2)
    raise(ArgumentError, "write a coupon as CODE:PERCENT") if percent.nil? || percent.empty?

    new(code.upcase, Integer(percent))
  end

  # A coupon named +code+ that takes +percent+ percent off, from 1 to 100.
  def initialize(code, percent)
    raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)

    @code = code
    @percent = percent
  end

  # What the coupon takes off +amount+, in cents.
  def amount_off(amount)
    amount * percent / 100
  end

  # The coupon's line on the invoice.
  def line
    "Coupon #{code}: #{percent}% off"
  end
end
#--
# SPDX-SnippetEnd
#++
