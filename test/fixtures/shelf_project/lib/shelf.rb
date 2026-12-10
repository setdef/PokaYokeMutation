# frozen_string_literal: true

# How many items fit on a shelf.
module Shelf
  def self.fits?(count, room)
    count <= room
  end
end
