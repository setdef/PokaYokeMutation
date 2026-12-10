# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/incremental/rests_on"
require "pym/shared_kernel/verification/poka_yoke"

module PokaYokeMutation
  # Checks which files each test rests on, by its test runner: for RSpec, the
  # file of the example and the file of the group it runs in, which its ID
  # names, and for Minitest, the files of every test of its class.
  class RestsOnTest < Minitest::Test
    parallelize_me!

    def poka_yoke(id, file, name: id.partition("#").last)
      SharedKernel::Verification::PokaYoke.new(id:, name:, file:, location: nil)
    end

    def rests_on(runner, *poka_yokes)
      Orchestrator::Incremental::RestsOn.of(runner, poka_yokes)
    end

    def test_an_rspec_example_rests_on_its_file_and_on_the_file_of_the_group_it_runs_in
      shared = poka_yoke("./spec/tax_spec.rb[1:1:1]", "spec/shared_spec.rb")
      own = poka_yoke("./spec/tax_spec.rb[1:2]", "spec/tax_spec.rb")

      assert_equal(
        { shared.id => ["spec/shared_spec.rb", "spec/tax_spec.rb"], own.id => ["spec/tax_spec.rb"] },
        rests_on("rspec", shared, own)
      )
    end

    def test_a_minitest_poka_yoke_rests_on_the_files_of_every_poka_yoke_of_its_class
      from_module = poka_yoke("CartTest#test_total", "test/support/cart_contract.rb")
      own = poka_yoke("CartTest#test_empty", "test/cart_test.rb")
      other = poka_yoke("TaxTest#test_rate", "test/tax_test.rb")
      files = ["test/support/cart_contract.rb", "test/cart_test.rb"]

      assert_equal(
        { from_module.id => files, own.id => files, other.id => ["test/tax_test.rb"] },
        rests_on("minitest", from_module, own, other)
      )
    end

    def test_a_minitest_poka_yoke_whose_class_and_method_names_hold_a_hash_sign_rests_on_the_files_of_its_class
      spec = poka_yoke("Cart#total#test_0001_adds #tax", "test/cart_test.rb", name: "test_0001_adds #tax")
      from_module = poka_yoke("Cart#total#test_rounds", "test/support/rounding.rb", name: "test_rounds")
      files = ["test/cart_test.rb", "test/support/rounding.rb"]

      assert_equal({ spec.id => files, from_module.id => files }, rests_on("minitest", spec, from_module))
    end

    def test_minitest_classes_whose_names_start_alike_up_to_a_hash_sign_rest_on_their_own_files
      total = poka_yoke("Cart#total#test_0001_adds", "test/total_test.rb", name: "test_0001_adds")
      empty = poka_yoke("Cart#empty#test_0001_adds", "test/empty_test.rb", name: "test_0001_adds")

      assert_equal(
        { total.id => ["test/total_test.rb"], empty.id => ["test/empty_test.rb"] },
        rests_on("minitest", total, empty)
      )
    end

    def test_a_minitest_class_whose_name_ends_in_the_name_of_a_method_rests_on_its_own_files
      plain = poka_yoke("Tax#test_rate", "test/tax_test.rb", name: "test_rate")
      nested = poka_yoke("Tax#test_rate#test_rate", "test/nested_test.rb", name: "test_rate")

      assert_equal(
        { plain.id => ["test/tax_test.rb"], nested.id => ["test/nested_test.rb"] },
        rests_on("minitest", plain, nested)
      )
    end

    def test_minitest_poka_yokes_that_tell_apart_one_class_and_method_by_their_files_rest_on_both_files
      first = poka_yoke("Tax#test_0001_adds [test/a_test.rb]", "test/a_test.rb", name: "test_0001_adds")
      second = poka_yoke("Tax#test_0001_adds [test/b_test.rb]", "test/b_test.rb", name: "test_0001_adds")
      files = ["test/a_test.rb", "test/b_test.rb"]

      assert_equal({ first.id => files, second.id => files }, rests_on("minitest", first, second))
    end

    def test_minitest_poka_yokes_in_files_whose_names_hold_the_methods_name_rest_on_the_files_of_their_class
      first = poka_yoke("Tax#test_rate [test/a#test_rate.rb]", "test/a#test_rate.rb", name: "test_rate")
      second = poka_yoke("Tax#test_rate [test/b_test.rb]", "test/b_test.rb", name: "test_rate")
      files = ["test/a#test_rate.rb", "test/b_test.rb"]

      assert_equal({ first.id => files, second.id => files }, rests_on("minitest", first, second))
    end

    def test_a_minitest_class_whose_poka_yokes_are_in_one_file_rests_on_that_file_once
      first = poka_yoke("TaxTest#test_rate", "test/tax_test.rb")
      second = poka_yoke("TaxTest#test_double", "test/tax_test.rb")

      assert_equal(
        { first.id => ["test/tax_test.rb"], second.id => ["test/tax_test.rb"] },
        rests_on("minitest", first, second)
      )
    end

    def test_a_poka_yoke_with_no_file_rests_on_no_file_of_its_own
      loose = poka_yoke("LooseTest#test_rate", nil)
      example = poka_yoke("./spec/loose_spec.rb[1:1]", nil)

      assert_equal(
        [{ loose.id => [] }, { example.id => ["spec/loose_spec.rb"] }],
        [rests_on("minitest", loose), rests_on("rspec", example)]
      )
    end
  end
end
