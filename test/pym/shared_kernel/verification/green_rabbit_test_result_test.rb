# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks that a green rabbit test's result holds each poka-yoke's result and
  # bucket, the static bucket, the files first loaded while a poka-yoke ran, and
  # its time, compares by value, and comes back equal from a round trip through
  # JSON.
  class GreenRabbitTestResultTest < Minitest::Test
    GreenRabbitTestResult = SharedKernel::Verification::GreenRabbitTestResult
    private_constant(:GreenRabbitTestResult)

    parallelize_me!

    include SampleValues

    def test_holds_its_members
      result = green_rabbit_test_result

      assert_equal(
        [
          [sample_result, sample_result(status: "passed", failure_message: nil)],
          { "Shop::DiscountTest#test_rate": [3, 4] }.transform_keys(&:to_s),
          [1],
          ["lib/shop/tax.rb"],
        ],
        [result.results, result.buckets, result.static_bucket, result.files_loaded_in_poka_yokes]
      )
    end

    def test_holds_the_time_its_poka_yokes_took
      assert_in_delta(1.75, green_rabbit_test_result.duration_ms)
    end

    def test_results_with_equal_members_are_equal
      assert_equal(green_rabbit_test_result, GreenRabbitTestResult.new(*green_rabbit_test_result.to_h.values))
    end

    def test_results_with_different_static_buckets_differ
      refute_equal(
        green_rabbit_test_result,
        GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, static_bucket: [2])
      )
    end

    def test_a_round_trip_through_json_gives_an_equal_result
      assert_equal(green_rabbit_test_result, GreenRabbitTestResult.from_json(green_rabbit_test_result.to_json))
    end

    def test_holds_the_files_that_loaded_before_the_hook_and_none_by_default
      files = ["/app/lib/shop/version.rb"]
      result = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, files_loaded_before_hook: files)

      assert_equal([files, []], [result.files_loaded_before_hook, green_rabbit_test_result.files_loaded_before_hook])
    end

    def test_the_files_that_loaded_before_the_hook_survive_a_round_trip_as_their_bytes
      names = ["/app/lib/caf\xE9.rb".b.force_encoding(Encoding::ISO_8859_1)]
      result = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, files_loaded_before_hook: names)
      read = GreenRabbitTestResult.from_json(result.to_json)

      kept = read.files_loaded_before_hook

      assert_equal([names, names.map(&:encoding)], [kept, kept.map(&:encoding)])
    end

    def test_holds_the_files_that_its_process_had_loaded_and_none_by_default
      files = ["/app/test/test_helper.rb", "/gems/minitest-6.1.0/lib/minitest.rb"]
      result = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, files_loaded: files)

      assert_equal([files, []], [result.files_loaded, green_rabbit_test_result.files_loaded])
    end

    def test_the_files_that_its_process_had_loaded_survive_a_round_trip_as_their_bytes
      names = ["/app/test/caf\xE9_test.rb".b.force_encoding(Encoding::ISO_8859_1)]
      result = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, files_loaded: names)
      read = GreenRabbitTestResult.from_json(result.to_json)

      assert_equal([names, names.map(&:encoding)], [read.files_loaded, read.files_loaded.map(&:encoding)])
    end

    def test_a_green_rabbit_test_of_no_poka_yokes_survives_a_round_trip
      result = GreenRabbitTestResult.new(
        results: [], buckets: {}, static_bucket: [], files_loaded_in_poka_yokes: [], duration_ms: 0.0
      )

      assert_equal(result, GreenRabbitTestResult.from_json(result.to_json))
    end

    def test_a_green_rabbit_test_with_a_result_found_a_poka_yoke_and_one_with_none_found_none
      none = GreenRabbitTestResult.new(
        results: [], buckets: {}, static_bucket: [], files_loaded_in_poka_yokes: [], duration_ms: 0.0
      )

      assert_equal([false, true], [green_rabbit_test_result.no_poka_yoke?, none.no_poka_yoke?])
    end

    def test_a_green_rabbit_test_of_only_skipped_poka_yokes_found_poka_yokes
      skipped = GreenRabbitTestResult.new(
        results: [sample_result(status: "skipped", failure_message: nil)],
        buckets: {},
        static_bucket: [],
        files_loaded_in_poka_yokes: [],
        duration_ms: 0.0
      )

      refute_predicate(skipped, :no_poka_yoke?)
    end

    def test_a_missing_list_of_results_is_refused
      members = { buckets: {}, static_bucket: [], files_loaded_in_poka_yokes: [], duration_ms: 0.0 }
      object = members.transform_keys(&:to_s)

      assert_raises(ArgumentError) { GreenRabbitTestResult.from_h(object) }
    end

    def test_holds_the_hit_counts_by_red_rabbit_and_none_by_default
      result = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, hit_counts: { 7 => 3 })

      assert_equal([{ 7 => 3 }, {}], [result.hit_counts, green_rabbit_test_result.hit_counts])
    end

    def test_the_hit_counts_survive_a_round_trip_with_their_ids_as_integers
      result = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, hit_counts: { 7 => 3, 12 => 1 })

      assert_equal({ 7 => 3, 12 => 1 }, GreenRabbitTestResult.from_json(result.to_json).hit_counts)
    end
  end
end
