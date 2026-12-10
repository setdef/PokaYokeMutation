# frozen_string_literal: true

require "minitest/autorun"

# The test evaluates the text of lib/discount.rb, as a host evaluates a
# plugin's file, so Ruby runs the file's original code.
Discount = Module.new
path = File.expand_path("../lib/discount.rb", __dir__)
Discount.instance_eval(File.read(path), path)

class DiscountTest < Minitest::Test
  def test_gives_ten_percent_from_a_hundred
    assert_equal(10, Discount.rate(100))
  end

  def test_gives_none_below_a_hundred
    assert_equal(0, Discount.rate(99))
  end
end
