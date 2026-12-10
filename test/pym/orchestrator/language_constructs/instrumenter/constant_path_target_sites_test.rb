# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/site_case")

# A constant path that an assignment writes to can't stand in parentheses, so each
# switch goes on the assignment, which can.
class ConstantPathTargetSitesTest < Minitest::Test
  include SiteCase

  def program(assignment)
    "module Shelf\n  Box = 1\nend\n#{assignment}\np Shelf.constants.sort\n"
  end

  def assert_target(assignment, holder)
    assert_site(program(assignment), ["Shelf::Box", "Shelf::Bag"], holder:)
  end

  def test_an_assignment
    assert_target("Shelf::Box = 2", Prism::ConstantPathWriteNode)
  end

  def test_an_or_assignment
    assert_target("Shelf::Box ||= 2", Prism::ConstantPathOrWriteNode)
  end

  def test_an_and_assignment
    assert_target("Shelf::Box &&= 2", Prism::ConstantPathAndWriteNode)
  end

  def test_an_operator_assignment
    assert_target("Shelf::Box += 1", Prism::ConstantPathOperatorWriteNode)
  end
end
