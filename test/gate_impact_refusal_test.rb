# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/gate_impact")

# Checks that a caller who asks for the narrow run alone never gets the whole
# gate.
class GateImpactRefusalTest < Minitest::Test
  parallelize_me!

  NARROW_CHANGE = %w[docs/guide.md].freeze
  WHOLE_CHANGE = %w[docs/guide.md lib/a.rb].freeze
  private_constant(:NARROW_CHANGE, :WHOLE_CHANGE)

  def refusal(word, changed)
    GateImpact.new(changed, "0123abc").refusal(word)
  end

  def test_a_change_that_needs_only_the_narrow_run_is_not_refused_when_it_is_asked_for
    assert_nil(refusal("narrow", NARROW_CHANGE))
  end

  def test_a_change_that_needs_the_whole_gate_is_refused_with_why_nothing_ran_and_what_to_run
    assert_equal(
      "gate:impact: refused. lib/a.rb differs from 0123abc, and checks besides RuboCop, the REUSE tool, and the " \
        "link check read it, so this change needs the whole gate, not the narrow run. Nothing ran. Run " \
        "`bundle exec rake` for the whole gate, or leave out `narrow` and gate:impact runs it.",
      refusal("narrow", WHOLE_CHANGE)
    )
  end

  def test_a_caller_that_did_not_ask_for_the_narrow_run_is_not_refused
    assert_nil(refusal("", WHOLE_CHANGE))
  end

  def test_any_other_word_is_refused_so_that_a_typo_never_starts_the_whole_gate
    error = assert_raises(ArgumentError) { refusal("narow", WHOLE_CHANGE) }

    assert_equal(%(gate:impact takes one option, "narrow", not "narow".), error.message)
  end

  def test_any_other_word_is_refused_for_a_change_that_needs_only_the_narrow_run_too
    assert_raises(ArgumentError) { refusal("narow", NARROW_CHANGE) }
  end
end
