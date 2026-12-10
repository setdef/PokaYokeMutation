# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/witness_evidence")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks which findings of the green rabbit test make the evidence of a
  # verification differ from an earlier one's, and which differences between
  # runs of the same poka-yokes are no change.
  class WitnessFindingsTest < Minitest::Test
    parallelize_me!

    include SampleValues
    include WitnessEvidence

    REACHED = "the poka-yokes that pym found in the green rabbit test, or what they reached,"
    private_constant(:REACHED)

    def found_with(**changes)
      SharedKernel::Verification::GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, **changes)
    end

    def buckets(*names)
      names.to_h { |name| [name.to_s, [3, 4]] }
    end

    def assert_reached(**changes)
      assert_equal(REACHED, change(found: found_with(**changes)))
    end

    def assert_no_change(**changes)
      assert_nil(change(found: found_with(**changes)))
    end

    def test_another_status_of_a_poka_yoke_is_a_change
      results = green_rabbit_test_result.results

      assert_reached(results: [results.first.with(status: "passed"), results.last])
    end

    def test_another_poka_yoke_is_a_change
      results = green_rabbit_test_result.results
      other = results.first.poka_yoke.with(name: "test_other")

      assert_reached(results: [results.first.with(poka_yoke: other), results.last])
    end

    def test_the_order_of_the_poka_yokes_is_a_change
      assert_reached(results: green_rabbit_test_result.results.reverse)
    end

    def test_fewer_poka_yokes_are_a_change
      assert_reached(results: green_rabbit_test_result.results.first(1))
    end

    def test_another_map_of_the_green_rabbit_test_is_a_change
      assert_reached(static_bucket: [2])
    end

    def test_other_red_rabbits_in_a_bucket_are_a_change
      assert_reached(buckets: { "Shop::DiscountTest#test_rate": [3] }.transform_keys(&:to_s))
    end

    def test_another_poka_yoke_for_a_bucket_is_a_change
      assert_reached(buckets: buckets("Shop::DiscountTest#test_other"))
    end

    def test_another_file_that_the_poka_yokes_loaded_in_the_poka_yokes_is_a_change
      assert_reached(files_loaded_in_poka_yokes: ["lib/shop/other.rb"])
    end

    def test_another_file_that_loaded_before_the_hook_is_a_change
      assert_reached(files_loaded_before_hook: ["lib/shop/other.rb"])
    end

    def test_a_failure_message_or_the_time_of_a_poka_yoke_is_no_change
      results = green_rabbit_test_result.results.map do |result|
        result.with(failure_message: "Expected 1", duration_ms: 9.0)
      end

      assert_no_change(results:)
    end

    def test_the_order_of_a_buckets_red_rabbits_is_no_change
      assert_no_change(buckets: green_rabbit_test_result.buckets.transform_values(&:reverse))
    end

    def test_the_time_that_the_poka_yokes_took_is_no_change
      assert_no_change(duration_ms: 99.0)
    end

    def test_the_order_of_the_buckets_and_of_the_files_is_no_change
      found = found_with(
        buckets: buckets("Shop::DiscountTest#test_rate", "Shop::TaxTest#test_rate"),
        static_bucket: [1, 2],
        files_loaded_in_poka_yokes: ["lib/shop/tax.rb", "lib/shop/cart.rb"],
        files_loaded_before_hook: ["lib/shop/a.rb", "lib/shop/b.rb"]
      )

      assert_nil(evidence(found: reordered(found)).change_since(evidence(found:)))
    end

    def reordered(found)
      found_with(
        buckets: found.buckets.to_a.reverse.to_h,
        static_bucket: found.static_bucket.reverse,
        files_loaded_in_poka_yokes: found.files_loaded_in_poka_yokes.reverse,
        files_loaded_before_hook: found.files_loaded_before_hook.reverse
      )
    end
  end
end
