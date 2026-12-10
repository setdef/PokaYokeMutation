# frozen_string_literal: true

require_relative("../support/incremental_runs")
require_relative("../support/rspec_environment")
require_relative("../test_helper")
require "tmpdir"

# Runs `pym verify --incremental` as a user runs it in a copy of an RSpec
# project whose tax examples are shared examples that one spec file defines
# and another includes, and runs it again once only the including file
# changed: the examples run with that file's `let`, so the red rabbits that
# they reach run through the poka-yokes again, and the stored result of every
# other red rabbit is reused.
class EndToEndIncrementalSharedExamplesTest < Minitest::Test
  include IncrementalRuns

  parallelize_me!

  SHOP = {
    ".config/pym/config.kdl": %(scope "lib/**/*.rb"\ntest-runner rspec\nreporters json\n),
    ".rspec": "--require spec_helper\n",
    "lib/discount.rb": "module Discount\n  def self.of(total) = (total >= 100) ? 10 : 0\nend\n",
    "lib/tax.rb": "module Tax\n  def self.of(amount) = amount * 2\nend\n",
    "spec/spec_helper.rb": "require \"discount\"\nrequire \"tax\"\n",
    "spec/discount_spec.rb": <<~RUBY,
      RSpec.describe(Discount) do
        it("gives a large order ten") { expect([Discount.of(150), Discount.of(50)]).to eq([10, 0]) }
      end
    RUBY
    "spec/shared_spec.rb": <<~RUBY,
      RSpec.shared_examples("a tax") do
        it("doubles the amount") { expect(Tax.of(amount)).to eq(amount * 2) }
      end
    RUBY
    "spec/tax_spec.rb": <<~RUBY,
      RSpec.describe(Tax) do
        let(:amount) { 3 }

        it_behaves_like("a tax")
      end
    RUBY
  }.freeze
  private_constant(:SHOP)

  # The first run, and the run after a change to the including file alone.
  def runs
    Dir.mktmpdir("pym-rspec-home-") do |home|
      env = RSpecEnvironment.free(home)
      in_project(SHOP) do |root, beats|
        first = incremental(root, beats, env)
        File.write(File.join(root, "spec", "tax_spec.rb"), SHOP[:"spec/tax_spec.rb"].sub("{ 3 }", "{ 4 }"))
        [first, incremental(root, beats, env)]
      end
    end
  end

  def test_a_change_to_the_file_that_includes_shared_examples_runs_the_red_rabbits_that_they_reach_again
    _first, second = runs
    tax = second.of("lib/tax.rb")

    assert_equal([[], second.statuses.keys - tax], [second.reused & tax, second.reused])
    refute_empty(tax)
  end
end
