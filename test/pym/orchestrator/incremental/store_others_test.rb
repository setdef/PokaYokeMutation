# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")
require "json"

# Checks which stored runs of other options a store writes beside a run's
# own, and what its file never holds.
class StoreOthersTest < Minitest::Test
  parallelize_me!

  include SampleValues
  include StoreRun

  REUSING = /\AReusing the stored results of 2 red rabbits /
  private_constant(:REUSING)

  def options(digit)
    evidence(options: digit.to_s * 64)
  end

  def runs
    [red_rabbit_test, red_rabbit_test.with(red_rabbit: red_rabbit.with(id: 8, file: "lib/shop/cart.rb"))]
  end

  def store_after(recall, given = runs)
    results = given.map { |run| red_rabbit_result.with(red_rabbit: run.red_rabbit) }
    recall.run_all(given, RedRabbitTests.new(results)) { |_result| nil }
  end

  def others_in_file
    JSON.parse(File.read(path))["others"]
  end

  def reusing?(digit)
    REUSING.match?(@store.recall(runs, options(digit)).line)
  end

  def test_the_stored_runs_of_every_other_options_are_kept_for_a_later_run_of_each
    [1, 2, 3].each { |digit| store_after(@store.recall(runs, options(digit))) }

    assert_equal([true, true], [reusing?(1), reusing?(2)])
  end

  def test_a_run_of_other_options_over_the_same_files_keeps_the_stored_run_too
    [1, 2].each { |digit| store_after(@store.recall(runs, options(digit))) }

    assert(reusing?(1))
  end

  def test_the_file_never_holds_a_stored_run_of_the_options_of_the_run_that_writes_it
    store_after(@store.recall(runs, options(1)))
    store_after(@store.forced(options(1), []))

    assert_empty(others_in_file)
  end

  def test_a_file_that_cannot_be_used_leaves_no_stored_run_of_other_options_from_an_earlier_use
    [1, 2, 3].each { |digit| store_after(@store.recall(runs, options(digit))) }
    File.write(path, "[")
    store_after(@store.recall(runs, options(1)))

    assert_empty(others_in_file)
  end

  def test_a_run_with_force_drops_the_results_of_its_files_by_their_bytes_whichever_encoding_names_them
    cafe = "lib/café.rb"
    given = [red_rabbit_test.with(red_rabbit: red_rabbit.with(file: cafe))]
    outcomes = [cafe, cafe.b].map do |file|
      store_after(@store.recall(given, options(1)), given)
      store_after(@store.forced(options(2), [file]), given)
      others_in_file
    end

    assert_equal([[], []], outcomes)
  end

  def test_a_run_with_force_drops_the_results_of_each_of_its_files_and_keeps_the_others
    store_after(@store.recall(runs, options(1)))
    store_after(@store.forced(options(2), ["lib/none.rb", "lib/shop/cart.rb"]), runs.take(1))

    assert_equal([1], others_in_file.map { |run| run["results"].size })
  end
end
