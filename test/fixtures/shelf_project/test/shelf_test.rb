# frozen_string_literal: true

require "test_helper"

# Checks what fits on a shelf.
class ShelfTest < Minitest::Test
  def test_fits_up_to_the_room
    assert(Shelf.fits?(3, 3))
    refute(Shelf.fits?(4, 3))
  end
end
