# frozen_string_literal: true

require_relative("../support/incremental_runs")
require_relative("../test_helper")

# Runs `pym verify --incremental` as a user runs it in a copy of a project
# whose two test files each reach the red rabbits of one file, and runs it
# again once a new test file rejects a red rabbit that was falsely accepted:
# the second verification runs through the poka-yokes only the red rabbits that
# the new poka-yoke reaches, and reuses the stored result of every other one.
class EndToEndIncrementalTestsTest < Minitest::Test
  include IncrementalRuns

  parallelize_me!

  # The discount poka-yoke falsely accepts the red rabbit that turns `>=` into `>`.
  SHOP = {
    ".config/pym/config.kdl": %(scope "lib/**/*.rb"\ntest-runner minitest\nreporters json\n),
    "lib/discount.rb": "module Discount\n  def self.of(total) = (total >= 100) ? 10 : 0\nend\n",
    "lib/tax.rb": "module Tax\n  def self.of(amount) = amount * 2\nend\n",
    "test/test_helper.rb": "require \"minitest/autorun\"\nrequire \"discount\"\nrequire \"tax\"\n",
    "test/discount_test.rb": <<~RUBY,
      require "test_helper"

      class DiscountTest < Minitest::Test
        def test_a_large_order_gets_ten
          assert_equal([10, 0], [Discount.of(150), Discount.of(50)])
        end
      end
    RUBY
    "test/tax_test.rb": <<~RUBY,
      require "test_helper"

      class TaxTest < Minitest::Test
        def test_tax_doubles
          assert_equal(6, Tax.of(3))
        end
      end
    RUBY
  }.freeze
  # A poka-yoke that rejects the red rabbit that SHOP's poka-yokes falsely accept.
  EDGE = <<~RUBY
    require "test_helper"

    class EdgeTest < Minitest::Test
      def test_an_order_of_a_hundred_gets_ten
        assert_equal(10, Discount.of(100))
      end
    end
  RUBY
  FALSELY_ACCEPTED = ["lib/discount.rb", "total > 100"].freeze
  private_constant(:SHOP, :EDGE, :FALSELY_ACCEPTED)

  # The first run, and the run after the new test.
  def runs
    in_project(SHOP) do |root, beats|
      first = incremental(root, beats)
      File.write(File.join(root, "test", "edge_test.rb"), EDGE)
      [first, incremental(root, beats)]
    end
  end

  def test_a_new_poka_yoke_rejecting_a_falsely_accepted_red_rabbit_runs_only_the_red_rabbits_it_reaches_reusing_the_rest
    first, second = runs
    reached = second.reached_by("EdgeTest#test_an_order_of_a_hundred_gets_ten")
    reused = second.reused
    line = /^Reusing the stored results of #{reused.size} red rabbits from .* running #{reached.size} red rabbits /

    assert_equal(%w[Survived Killed], [first.status_of(*FALSELY_ACCEPTED), second.status_of(*FALSELY_ACCEPTED)])
    assert_equal([second.statuses.keys - reached, []], [reused, second.of("lib/tax.rb") - reused])
    assert_match(line, second.err)
  end
end
