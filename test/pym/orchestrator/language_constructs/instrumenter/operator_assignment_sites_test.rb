# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/site_case")

# At the top level of a file or in a class body, no node around an operator
# assignment holds a switch.
class OperatorAssignmentSitesTest < Minitest::Test
  include SiteCase

  def test_an_operator_assignment_to_an_instance_variable
    assert_site("@n = 1\n@n += 2\np @n\n", ["@n += 2", "@n -= 2"], holder: Prism::InstanceVariableOperatorWriteNode)
  end

  def test_an_or_assignment_to_an_instance_variable
    assert_site("@n = nil\n@n ||= 2\np @n\n", ["@n ||= 2", "@n &&= 2"], holder: Prism::InstanceVariableOrWriteNode)
  end

  def test_an_and_assignment_to_an_instance_variable
    assert_site("@n = 1\n@n &&= 2\np @n\n", ["@n &&= 2", "@n ||= 2"], holder: Prism::InstanceVariableAndWriteNode)
  end

  def test_an_operator_assignment_to_a_class_variable
    source = "class C\n  @@n = 1\n  @@n += 2\n  p @@n\nend\n"

    assert_site(source, ["@@n += 2", "@@n -= 2"], holder: Prism::ClassVariableOperatorWriteNode)
  end

  def test_an_or_assignment_to_a_class_variable
    source = "class C\n  @@n = nil\n  @@n ||= 2\n  p @@n\nend\n"

    assert_site(source, ["@@n ||= 2", "@@n &&= 2"], holder: Prism::ClassVariableOrWriteNode)
  end

  def test_an_and_assignment_to_a_class_variable
    source = "class C\n  @@n = 1\n  @@n &&= 2\n  p @@n\nend\n"

    assert_site(source, ["@@n &&= 2", "@@n ||= 2"], holder: Prism::ClassVariableAndWriteNode)
  end

  def test_an_operator_assignment_to_a_global_variable
    assert_site("$n = 1\n$n += 2\np $n\n", ["$n += 2", "$n -= 2"], holder: Prism::GlobalVariableOperatorWriteNode)
  end

  def test_an_or_assignment_to_a_global_variable
    assert_site("$n = nil\n$n ||= 2\np $n\n", ["$n ||= 2", "$n &&= 2"], holder: Prism::GlobalVariableOrWriteNode)
  end

  def test_an_and_assignment_to_a_global_variable
    assert_site("$n = 1\n$n &&= 2\np $n\n", ["$n &&= 2", "$n ||= 2"], holder: Prism::GlobalVariableAndWriteNode)
  end

  def test_an_operator_assignment_to_an_index
    source = "h = { k: 1 }\nh[:k] += 2\np h\n"

    assert_site(source, ["h[:k] += 2", "h[:k] -= 2"], holder: Prism::IndexOperatorWriteNode)
  end

  def test_an_and_assignment_to_an_index
    source = "h = { k: 1 }\nh[:k] &&= 2\np h\n"

    assert_site(source, ["h[:k] &&= 2", "h[:k] ||= 2"], holder: Prism::IndexAndWriteNode)
  end

  def test_an_operator_assignment_to_a_constant
    assert_site("N = 1\nN += 2\np N\n", ["N += 2", "N -= 2"], holder: Prism::ConstantOperatorWriteNode)
  end

  def test_an_or_assignment_to_a_constant
    assert_site("N ||= 2\np N\n", ["N ||= 2", "N &&= 2"], holder: Prism::ConstantOrWriteNode)
  end

  def test_an_and_assignment_to_a_constant
    assert_site("N = 1\nN &&= 2\np N\n", ["N &&= 2", "N ||= 2"], holder: Prism::ConstantAndWriteNode)
  end

  def test_an_assignment_to_a_constant_path
    source = "module M\nend\nM::N = 1\np M::N\n"

    assert_site(source, ["M::N = 1", "M::N = 2"], holder: Prism::ConstantPathWriteNode)
  end

  def test_an_operator_assignment_to_a_constant_path
    source = "module M\n  N = 1\nend\nM::N += 2\np M::N\n"

    assert_site(source, ["M::N += 2", "M::N -= 2"], holder: Prism::ConstantPathOperatorWriteNode)
  end

  def test_an_or_assignment_to_a_constant_path
    source = "module M\nend\nM::N ||= 2\np M::N\n"

    assert_site(source, ["M::N ||= 2", "M::N &&= 2"], holder: Prism::ConstantPathOrWriteNode)
  end

  def test_an_and_assignment_to_a_constant_path
    source = "module M\n  N = 1\nend\nM::N &&= 2\np M::N\n"

    assert_site(source, ["M::N &&= 2", "M::N ||= 2"], holder: Prism::ConstantPathAndWriteNode)
  end

  def test_an_or_assignment_to_an_attribute
    source = "o = Struct.new(:n).new(nil)\no.n ||= 2\np o.n\n"

    assert_site(source, ["o.n ||= 2", "o.n &&= 2"], holder: Prism::CallOrWriteNode)
  end

  def test_an_and_assignment_to_an_attribute
    source = "o = Struct.new(:n).new(1)\no.n &&= 2\np o.n\n"

    assert_site(source, ["o.n &&= 2", "o.n ||= 2"], holder: Prism::CallAndWriteNode)
  end

  def test_a_safe_navigation_or_assignment
    source = "o = Struct.new(:n).new(nil)\no&.n ||= 2\np o.n\n"

    assert_site(source, ["o&.n ||= 2", "o&.n &&= 2"], holder: Prism::CallOrWriteNode)
  end

  def test_a_safe_navigation_and_assignment
    source = "o = Struct.new(:n).new(1)\no&.n &&= 2\np o.n\n"

    assert_site(source, ["o&.n &&= 2", "o&.n ||= 2"], holder: Prism::CallAndWriteNode)
  end
end
