# frozen_string_literal: true

# Every red rabbit here is a runtime red rabbit, and the red rabbit that makes
# `held?` true comes after the others.
module Ledger
  def self.total(left, right)
    left + right
  end

  def self.more?(left, right)
    left > right
  end

  def self.held?
    false
  end
end
