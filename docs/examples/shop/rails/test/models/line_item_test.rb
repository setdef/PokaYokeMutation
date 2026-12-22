# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

require "test_helper"

# The poka-yokes of a line item.
class LineItemTest < ActiveSupport::TestCase
  test "a line item belongs to an invoice" do
    assert_not(LineItem.new(description: "Widget", price: 40_00).valid?)
  end
end
#--
# SPDX-SnippetEnd
#++
