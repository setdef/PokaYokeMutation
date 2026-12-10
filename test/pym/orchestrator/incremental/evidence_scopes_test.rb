# frozen_string_literal: true

require_relative("../../../support/stored_runs")
require_relative("../../../test_helper")

# Checks which stored verifications of other options a verification keeps
# beside its own: those of other options whose poka-yokes ran the same code,
# whatever files each verification's scope held.
class EvidenceScopesTest < Minitest::Test
  parallelize_me!

  include StoredRuns

  OTHER = "1" * 64
  private_constant(:OTHER)

  def kept(other)
    evidence.nearby([Struct.new(:evidence).new(other)]).size
  end

  def test_runs_of_the_same_options_have_the_same_options_whatever_their_scope
    assert(evidence.same_options?(evidence(scope: OTHER)))
  end

  def test_runs_of_other_options_do_not_have_the_same_options
    refute(evidence.same_options?(evidence(options: OTHER)))
  end

  def test_a_run_of_other_options_that_ran_the_same_code_is_kept
    assert_equal(1, kept(evidence(options: OTHER)))
  end

  def test_a_run_of_other_files_that_found_other_static_red_rabbits_is_kept
    assert_equal(1, kept(evidence(options: OTHER, scope: OTHER, green_rabbit_test: OTHER)))
  end

  def test_a_run_of_the_same_options_is_not_kept_beside_the_run_that_replaces_it
    assert_equal(0, kept(evidence(scope: OTHER)))
  end

  def test_a_run_of_other_options_whose_poka_yokes_ran_other_code_is_not_kept
    code = [
      evidence(options: OTHER, tools: OTHER),
      evidence(options: OTHER, ruby: OTHER),
      evidence(options: OTHER, loaded: OTHER),
    ]

    assert_equal([0, 0, 0], code.map { |other| kept(other) })
  end
end
