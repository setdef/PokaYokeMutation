# frozen_string_literal: true

require "test_helper"

# Checks the price with tax.
class PriceTest < Minitest::Test
  def test_taxed_adds_a_tenth
    assert_equal(110, Price.taxed(100))
  end
end
