# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

require "minitest/autorun"
require_relative "../lib/coupon"

# The poka-yokes of Coupon.
class CouponTest < Minitest::Test
  # A coupon takes its percentage of an amount off it.
  def test_takes_its_percentage_off
    assert_equal(15_00, Coupon.new("SPRING", 25).amount_off(60_00))
  end

  # A coupon may take from 1 to 100 percent off.
  def test_takes_from_1_to_100_percent_off
    assert_equal([1, 100], [Coupon.new("ONE", 1).percent, Coupon.new("ALL", 100).percent])
  end

  # A coupon can't take 0 percent off.
  def test_refuses_0_percent
    assert_raises(ArgumentError) { Coupon.new("ZERO", 0) }
  end

  # A coupon can't take more than 100 percent off.
  def test_refuses_more_than_100_percent
    assert_raises(ArgumentError) { Coupon.new("MORE", 101) }
  end

  # A coupon has a line for the invoice.
  def test_has_a_line_for_the_invoice
    assert_kind_of(String, Coupon.new("SPRING", 25).line)
  end
end
#--
# SPDX-SnippetEnd
#++
