# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on Minitest projects whose spec-style
# tests give two describe blocks the same name. Minitest runs both blocks.
# When the two blocks' it texts are the same and the blocks are in two files,
# the run tells the two tests apart by their files. When they are in one
# file, nothing tells them apart, so the run stops with status 2, says which
# tests and which file, and writes no bug report.
class EndToEndSameTestIdTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  SPEC_FILE = <<~RUBY
    require "test_helper"

    describe "Taxed" do
      it "%<text>s" do
        %<check>s
      end
    end
  RUBY
  TOTAL = "_(Shop::Price.total(10, 2)).must_equal(12)"
  ONE_FILE = { "test/taxed_test.rb": format(SPEC_FILE, text: "works", check: TOTAL) * 2 }.freeze
  OTHER_TEXT = {
    "test/taxed_a_test.rb": format(SPEC_FILE, text: "adds the tax", check: TOTAL),
    "test/taxed_b_test.rb": format(SPEC_FILE, text: "adds the tax again", check: TOTAL),
  }.freeze
  # Each poka-yoke rejects the red rabbits of one file, and no other poka-yoke reaches them.
  TWO_FILES = {
    ".config/pym/config.kdl": %(scope "lib/**/*.rb"\ntest-runner minitest\nreporters json\n),
    "lib/discount.rb": "module Discount\n  def self.of(total) = (total >= 100) ? 10 : 0\nend\n",
    "lib/tax.rb": "module Tax\n  def self.of(amount) = amount * 2\nend\n",
    "test/test_helper.rb": "require \"minitest/autorun\"\nrequire \"discount\"\nrequire \"tax\"\n",
    "test/tax_test.rb": format(SPEC_FILE, text: "works", check: "_(Tax.of(3)).must_equal(6)"),
    "test/discount_test.rb": format(SPEC_FILE, text: "works", check: "_(Discount.of(100)).must_equal(10)"),
  }.freeze
  private_constant(:ONE_FILE, :OTHER_TEXT, :SPEC_FILE, :TOTAL, :TWO_FILES)

  def test_a_red_rabbit_that_one_of_two_poka_yokes_of_one_id_rejects_is_rejected_by_that_poka_yokes_id_with_its_file
    outcome = run_in_copy(TWO_FILES)

    assert_equal(0, outcome.status, outcome.err)
    assert_equal(
      [
        ["Killed", ["Taxed#test_0001_works [test/tax_test.rb]"]],
        ["Killed", ["Taxed#test_0001_works [test/discount_test.rb]"]],
      ],
      [rejection(outcome, "lib/tax.rb", "amount / 2"), rejection(outcome, "lib/discount.rb", "total > 100")]
    )
  end

  def test_two_describe_blocks_of_one_name_with_one_it_text_in_one_file_stop_the_run_naming_the_poka_yoke_and_its_file
    outcome = run_in_copy(["sample_project", ONE_FILE])

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, 'Two poka-yokes have the ID "Taxed#test_0001_works", in test/taxed_test.rb.')
    refute_bug_report(outcome.err)
  end

  def test_two_describe_blocks_of_one_name_with_different_it_texts_run_every_poka_yoke_by_its_class_and_method
    outcome = run_in_copy(["sample_project", OTHER_TEXT])
    poka_yokes = outcome.report["testFiles"].values.flat_map { |file| file["tests"].map { |each| each["id"] } }

    assert_equal(0, outcome.status)
    assert_includes(poka_yokes, "Taxed#test_0001_adds the tax")
    assert_includes(poka_yokes, "Taxed#test_0001_adds the tax again")
  end

  private def rejection(outcome, file, replacement)
    red_rabbit = outcome.report["files"][file]["mutants"].find { |each| each["replacement"] == replacement }
    red_rabbit.values_at("status", "killedBy")
  end
end
