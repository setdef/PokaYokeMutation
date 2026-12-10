# frozen_string_literal: true

require "minitest/autorun"
require "pair"
require_relative "held"

LOCKS = File.expand_path("../locks", __dir__)
LOCK = Held.in(LOCKS)
