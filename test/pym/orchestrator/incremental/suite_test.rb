# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/incremental/suite"

module PokaYokeMutation
  # Checks what a suite tells of the poka-yokes of two verifications: which
  # test files changed, which poka-yokes are in them, and whether the
  # poka-yokes of the other files are as the green rabbit test found them
  # before.
  class SuiteTest < Minitest::Test
    parallelize_me!

    include SampleValues

    DISCOUNT = "Shop::DiscountTest#test_rate"
    TAX = "Shop::TaxTest#test_rate"
    EDGE = "Shop::EdgeTest#test_hundred"
    FILES = {
      DISCOUNT => "test/shop/discount_test.rb",
      TAX => "test/shop/tax_test.rb",
      EDGE => "test/edge_test.rb",
    }.freeze
    DIGESTS = { FILES[DISCOUNT] => "a" * 64, FILES[TAX] => "b" * 64 }.freeze
    BUCKETS = { DISCOUNT => [3, 4], TAX => [5] }.freeze
    # Stands for the test files, with the digests and the files that each
    # test rests on that a test gives.
    TestFilesOf = Data.define(:digests, :rests_on)
    private_constant(:DISCOUNT, :TAX, :EDGE, :FILES, :DIGESTS, :BUCKETS, :TestFilesOf)

    def result(id, status: "passed", file: FILES[id])
      poka_yoke = SharedKernel::Verification::PokaYoke.new(id:, name: id.split("#").last, file:, location: nil)
      SharedKernel::Verification::PokaYokeResult.new(poka_yoke:, status:, failure_message: nil, duration_ms: 1.0)
    end

    def found(ids = [DISCOUNT, TAX], buckets: BUCKETS, results: ids.map { |id| result(id) })
      empty = { static_bucket: [], files_loaded_in_poka_yokes: [] }
      SharedKernel::Verification::GreenRabbitTestResult.new(results:, buckets:, **empty, duration_ms: 2.0)
    end

    # The suite of `green_rabbit_test`, each test resting on its own file unless
    # `rests_on` says otherwise.
    def suite(digests = DIGESTS, green_rabbit_test = found, rests_on: {})
      own = green_rabbit_test.results.to_h { |result| [result.poka_yoke.id, [result.poka_yoke.file].compact] }
      Orchestrator::Incremental::Suite.of(TestFilesOf.new(digests:, rests_on: own.merge(rests_on)), green_rabbit_test)
    end

    # What changed in `now` since the suite of two unchanged files.
    def changes(now)
      now.changes_since(suite)
    end

    def with_tax_changed(green_rabbit_test = found)
      suite(DIGESTS.merge(FILES[TAX] => "c" * 64), green_rabbit_test)
    end

    def reach?(now, *ids)
      changes(now).reach?(ids)
    end

    def test_the_same_poka_yokes_and_files_are_no_change
      unchanged = changes(suite)

      assert_equal([true, true, false], [unchanged.none?, unchanged.alike_elsewhere?, reach?(suite, DISCOUNT)])
    end

    def test_a_changed_test_file_changes_the_poka_yokes_in_it_and_no_other
      now = with_tax_changed

      assert_equal([false, true, false], [changes(now).none?, reach?(now, TAX), reach?(now, DISCOUNT)])
    end

    def test_a_new_test_file_changes_the_poka_yokes_in_it
      green_rabbit_test = found([DISCOUNT, EDGE, TAX], buckets: BUCKETS.merge(EDGE => [3]))
      now = suite(DIGESTS.merge(FILES[EDGE] => "d" * 64), green_rabbit_test)

      assert_equal(
        [false, true, true],
        [changes(now).none?, changes(now).alike_elsewhere?, reach?(now, DISCOUNT, EDGE)]
      )
    end

    def test_a_removed_test_file_changes_the_poka_yokes_that_were_in_it
      now = suite(DIGESTS.except(FILES[TAX]), found([DISCOUNT], buckets: BUCKETS.except(TAX)))

      assert_equal([false, true, true], [changes(now).none?, changes(now).alike_elsewhere?, reach?(now, TAX)])
    end

    def test_a_poka_yoke_that_rests_on_two_files_is_changed_when_either_changes
      both = { DISCOUNT => [FILES[DISCOUNT], FILES[TAX]] }
      earlier = suite(rests_on: both)
      now = suite(DIGESTS.merge(FILES[TAX] => "c" * 64), rests_on: both)
      since = now.changes_since(earlier)

      assert_equal([true, true], [since.reach?([DISCOUNT]), since.alike_elsewhere?])
    end

    def test_the_poka_yokes_of_a_changed_file_can_differ_in_any_way_and_the_rest_stays_alike
      differing = found(results: [result(TAX, status: "skipped"), result(DISCOUNT)], buckets: BUCKETS.merge(TAX => [9]))

      assert_predicate(changes(with_tax_changed(differing)), :alike_elsewhere?)
    end

    def test_another_status_or_bucket_of_a_poka_yoke_in_an_unchanged_file_is_unlike
      other_status = found(results: [result(DISCOUNT, status: "skipped"), result(TAX)])
      other_bucket = found(buckets: BUCKETS.merge(DISCOUNT => [3]))

      alike = [other_status, other_bucket].map { |each| changes(suite(DIGESTS, each)).alike_elsewhere? }

      assert_equal([false, false], alike)
    end

    def test_the_order_of_the_poka_yokes_of_unchanged_files_is_unlike_when_it_differs
      refute_predicate(changes(suite(DIGESTS, found([TAX, DISCOUNT]))), :alike_elsewhere?)
    end

    def test_a_poka_yoke_with_no_file_is_in_no_changed_file_and_is_compared_as_it_was_found
      loose = "Shop::LooseTest#test_rate"
      earlier = found(results: [result(DISCOUNT), result(loose, file: nil)], buckets: BUCKETS.merge(loose => [1]))
      now = with_tax_changed(found(results: earlier.results, buckets: BUCKETS.merge(loose => [2])))
      since = now.changes_since(suite(DIGESTS, earlier))

      assert_equal([false, false], [since.reach?([loose]), since.alike_elsewhere?])
    end

    def test_a_suite_survives_a_round_trip_through_json
      assert_equal(suite, Orchestrator::Incremental::Suite.from_json(suite.to_json))
    end

    def refusal(shape)
      error = assert_raises(ArgumentError) { Orchestrator::Incremental::Suite.from_json(JSON.generate(shape)) }
      error.message
    end

    def test_a_suite_of_another_shape_is_refused
      shapes = [
        { files: [], poka_yokes: [] },
        { files: { a: 1 }, poka_yokes: [] },
        { files: {}, poka_yokes: {} },
        { files: {}, poka_yokes: [%w[a]] },
        { files: {}, poka_yokes: [["a", "b", 3]] },
      ]
      messages = shapes.map { |shape| refusal(shape) }

      assert_equal(["the stored poka-yokes and their files aren't in the form that pym stores them in"] * 5, messages)
    end
  end
end
