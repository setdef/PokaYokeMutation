# frozen_string_literal: true

require "test_helper"

class DoublerTest < Minitest::Test
  def test_twice_doubles
    assert_equal(6, Doubler.twice(3))
  end
end
