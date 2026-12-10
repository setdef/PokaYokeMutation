# frozen_string_literal: true

module Shop
  # The constant's value is set while the file loads, so its red rabbit is
  # static, and a poka-yoke that checks the greeting rejects it.
  GREETING = "Welcome"
  public_constant(:GREETING)
end
