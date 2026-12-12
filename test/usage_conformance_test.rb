# frozen_string_literal: true

require_relative("support/usage_conformance")
require_relative("support/usage_spec")
require_relative("test_helper")

# Holds pym.usage.kdl, which the gem ships and pym reads its words from, to
# Usage's specification.
class UsageConformanceTest < Minitest::Test
  parallelize_me!

  def test_pym_usage_kdl_has_no_fault
    assert_empty(UsageConformance.new(UsageSpec::PATH).faults)
  end
end
