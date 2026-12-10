# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")

# Checks what a store keeps of the verifications of other options, as of a
# verification whose scope holds fewer files: it keeps them for a later
# verification of their options while the code that the poka-yokes ran is the
# same, and a verification with force drops the results of the red rabbits of
# its files from them.
class StoreScopesTest < Minitest::Test
  parallelize_me!

  include SampleValues
  include StoreRun

  WHOLE = "1" * 64
  NARROW = "2" * 64
  CART = "lib/shop/cart.rb"
  private_constant(:WHOLE, :NARROW, :CART)

  def whole
    evidence(options: WHOLE)
  end

  def narrow(loaded: "0" * 64)
    evidence(options: NARROW, scope: "b" * 64, loaded:)
  end

  def cart_runs
    [red_rabbit_test.with(red_rabbit: red_rabbit.with(id: 8, file: CART))]
  end

  def runs
    [red_rabbit_test, *cart_runs]
  end

  def store_after(recall, given = runs)
    results = given.map { |run| red_rabbit_result.with(red_rabbit: run.red_rabbit) }
    recall.run_all(given, RedRabbitTests.new(results)) { |_result| nil }
  end

  def test_a_run_of_other_options_runs_every_red_rabbit_through_the_poka_yokes_and_says_that_the_options_changed
    store_after(@store.recall(runs, whole))

    assert_match(
      /: the options that the results rest on changed since the verification of /,
      @store.recall(runs.take(1), narrow).line
    )
  end

  def test_a_later_run_of_the_first_options_reuses_their_results_after_a_run_of_other_options
    store_after(@store.recall(runs, whole))
    store_after(@store.recall(runs.take(1), narrow), runs.take(1))

    assert_equal(
      "Reusing the stored results of 2 red rabbits from the verification of 2026-12-01 09:14:03 UTC: none of the " \
        "files, options, or Ruby that those results rest on has changed, so pym doesn't run those red rabbits " \
        "through your poka-yokes again.",
      @store.recall(runs, whole).line
    )
  end

  def test_a_run_whose_poka_yokes_loaded_other_files_drops_the_runs_of_other_options
    store_after(@store.recall(runs, whole))
    store_after(@store.recall(runs.take(1), narrow(loaded: "9" * 64)), runs.take(1))

    assert_match(/\ARunning every red rabbit through your poka-yokes, /, @store.recall(runs, whole).line)
  end

  def test_a_run_with_force_says_so
    assert_equal(
      "Running every red rabbit through your poka-yokes, and storing the results in " \
        "reports/pym-incremental.json: force is true.",
      @store.forced(whole, [CART]).line
    )
  end

  def test_after_a_run_with_force_a_run_of_other_options_runs_the_red_rabbits_of_the_forced_files_through_the_poka_yokes
    store_after(@store.recall(runs, whole))
    store_after(@store.forced(narrow, [CART.b]), cart_runs)

    assert_equal(
      "Reusing the stored results of 1 red rabbit from the verification of 2026-12-01 09:14:03 UTC, running 1 red " \
        "rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: none of the files, " \
        "options, or Ruby that the stored results rest on has changed since the verification of 2026-12-01 " \
        "09:14:03 UTC, but the file doesn't hold results for these red rabbits.",
      @store.recall(runs, whole).line
    )
  end

  def test_a_run_with_force_drops_a_run_of_other_options_that_it_leaves_with_no_result
    store_after(@store.recall(cart_runs, whole), cart_runs)
    store_after(@store.forced(narrow, [CART]), cart_runs)

    assert_match(/: the options that the results rest on changed since /, @store.recall(cart_runs, whole).line)
  end
end
