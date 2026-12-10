# frozen_string_literal: true

# The same checks as the Minitest sample's tests. This suite's bundle has
# rspec-core and not rspec-expectations, so each example fails by raising,
# as an expectation that isn't met raises.
RSpec.describe(Shop) do
  it("adds the tax to the total") { raise unless Shop::Price.total(10, 2) == 12 }
  it("counts a pensioner as a senior") { raise unless Shop::Price.senior?(70) }
  it("counts no child as a senior") { raise if Shop::Price.senior?(8) }
  it("ends a countdown at zero") { raise if Shop::Countdown.from(3).nonzero? }
  it("welcomes") { raise unless Shop::GREETING == "Welcome" }
end
