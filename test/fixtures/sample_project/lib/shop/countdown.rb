# frozen_string_literal: true

module Shop
  # The red rabbit that adds 1 at each step never reaches 0, so its poka-yoke
  # runs past the time limit.
  module Countdown
    def self.from(count)
      count -= 1 while count.positive?
      count
    end
  end
end
