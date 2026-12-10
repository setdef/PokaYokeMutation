# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/site_case")

# The switch and the plain red rabbit don't run alike in these traps, which the design
# accepts: docs/contributors/design/mutant-placement.md lists them.
class TrapSitesTest < Minitest::Test
  include SiteCase

  REGEXP_CONDITION = "$_ = 'foo'\np :y if /foo/\n"
  private_constant(:REGEXP_CONDITION)

  def test_a_local_declared_under_a_switch_stays_declared_when_its_statement_is_removed
    source = "x = 1\np x\n"
    red_rabbit = site_red_rabbit(source, 1, "x = 1", "nil")
    switched_source = instrumented(source, [red_rabbit]).source
    plain_source = plain_red_rabbit(source, red_rabbit, Prism::LocalVariableWriteNode)
    (output, errors, status), switched = Dir.mktmpdir do |folder|
      [run_ruby(folder, plain_source), run_ruby(folder, switched_source, red_rabbit.id)]
    end

    assert_equal(["", 1], [output, status], "The plain mutant raises, since x isn't declared.")
    assert_match(/undefined local variable or method [`']x'/, errors)
    assert_equal(["nil\n", "", 0], switched, "The switch declares x, as nil.")
  end

  def test_a_regexp_literal_in_a_condition_prints_what_its_red_rabbit_prints
    switched_source = instrumented(REGEXP_CONDITION, [regexp_red_rabbit]).source

    assert_instance_of(Prism::IfNode, switched_node(switched_source, 1))
    Dir.mktmpdir do |folder|
      assert_equal(printed(folder, REGEXP_CONDITION), printed(folder, switched_source), "With no mutant active.")
      plain = plain_red_rabbit(REGEXP_CONDITION, regexp_red_rabbit, Prism::IfNode)

      assert_equal(printed(folder, plain), printed(folder, switched_source, 1))
    end
  end

  def test_a_regexp_literal_in_a_condition_warns_once_for_each_branch
    programs = [REGEXP_CONDITION, instrumented(REGEXP_CONDITION, [regexp_red_rabbit]).source]
    warnings = Dir.mktmpdir { |folder| programs.map { |program| run_ruby(folder, program)[1] } }

    assert_equal([1, 2], warnings.map { |errors| errors.scan("warning: regex literal in condition").size })
  end

  def regexp_red_rabbit
    site_red_rabbit(REGEXP_CONDITION, 1, "/foo/", "/bar/")
  end

  def printed(folder, program, active = nil)
    run_ruby(folder, program, active).values_at(0, 2)
  end
end
