# frozen_string_literal: true

# PREFIX's value is a static red rabbit's site, so that red rabbit runs through
# the poka-yokes in a fresh process on every system, and the method's red rabbits
# run through them as the system's runtime red rabbits do.
module Greeting
  PREFIX = "Hello, "
  private_constant(:PREFIX)

  def self.for(name)
    "#{PREFIX}#{name}!"
  end
end
