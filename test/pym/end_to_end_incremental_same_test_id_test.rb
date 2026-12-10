# frozen_string_literal: true

require_relative("../support/incremental_runs")
require_relative("../test_helper")

# Runs `pym verify --incremental` as a user runs it in a copy of a Minitest
# project whose two test files each hold a describe block of one name with one
# it text, and runs it again once one of the two files changes. The two
# poka-yokes have one class's name, so each rests on the files of both, and the
# second verification runs every red rabbit that either reaches through the
# poka-yokes again, and reuses the stored result of every red rabbit that only
# another class's poka-yoke reaches.
class EndToEndIncrementalSameTestIdTest < Minitest::Test
  include IncrementalRuns

  parallelize_me!

  SPEC_FILE = <<~RUBY
    require "test_helper"

    describe "Shop" do
      it "works" do
        %s
      end
    end
  RUBY
  # The discount poka-yoke falsely accepts the red rabbit that turns `>=` into `>`.
  SHOP = {
    ".config/pym/config.kdl": %(scope "lib/**/*.rb"\ntest-runner minitest\nreporters json\n),
    "lib/discount.rb": "module Discount\n  def self.of(total) = (total >= 100) ? 10 : 0\nend\n",
    "lib/tax.rb": "module Tax\n  def self.of(amount) = amount * 2\nend\n",
    "lib/label.rb": "module Label\n  def self.of(name) = name.upcase\nend\n",
    "test/test_helper.rb": "require \"minitest/autorun\"\nrequire \"discount\"\nrequire \"tax\"\nrequire \"label\"\n",
    "test/tax_test.rb": format(SPEC_FILE, "_(Tax.of(3)).must_equal(6)"),
    "test/discount_test.rb": format(SPEC_FILE, "_([Discount.of(150), Discount.of(50)]).must_equal([10, 0])"),
    "test/label_test.rb": <<~RUBY,
      require "test_helper"

      class LabelTest < Minitest::Test
        def test_upcases = assert_equal("TEA", Label.of("tea"))
      end
    RUBY
  }.freeze
  # The discount poka-yoke, changed so that it rejects the red rabbit that SHOP's poka-yokes
  # falsely accept.
  EDGE = format(SPEC_FILE, "_([Discount.of(150), Discount.of(100), Discount.of(50)]).must_equal([10, 10, 0])")
  FALSELY_ACCEPTED = ["lib/discount.rb", "total > 100"].freeze
  DISCOUNT = "Shop#test_0001_works [test/discount_test.rb]"
  TAX = "Shop#test_0001_works [test/tax_test.rb]"
  private_constant(:DISCOUNT, :EDGE, :SHOP, :SPEC_FILE, :FALSELY_ACCEPTED, :TAX)

  # The first run, and the run after the change to the discount test.
  def runs
    in_project(SHOP) do |root, beats|
      first = incremental(root, beats)
      File.write(File.join(root, "test", "discount_test.rb"), EDGE)
      [first, incremental(root, beats)]
    end
  end

  def test_a_change_to_one_of_two_files_runs_the_red_rabbits_that_either_poka_yoke_reaches_and_reuses_the_rest
    first, second = runs

    assert_equal(%w[Survived Killed], [first.status_of(*FALSELY_ACCEPTED), second.status_of(*FALSELY_ACCEPTED)])
    assert_equal(second.of("lib/label.rb"), second.reused)
    assert_equal(
      [second.of("lib/tax.rb"), second.of("lib/discount.rb")], [second.reached_by(TAX), second.reached_by(DISCOUNT)]
    )
  end
end
