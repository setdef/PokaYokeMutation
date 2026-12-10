# frozen_string_literal: true

require_relative("../support/incremental_runs")
require_relative("../support/rspec_environment")
require_relative("../test_helper")
require "tmpdir"

# Runs `pym verify --incremental` as a user runs it in a copy of an RSpec
# project whose spec folder holds a file that defines no example, only a
# shared context, and runs it again once that file changed. RSpec loads spec
# files with `load`, which adds nothing to Ruby's list of loaded features, but
# the examples that include the context run with its `let`, so, as for any
# file that the poka-yokes load and that defines no poka-yoke, `pym` runs every
# red rabbit through the poka-yokes again.
class EndToEndIncrementalSpecFilesTest < Minitest::Test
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
    "spec/amount_context_spec.rb": "RSpec.shared_context(\"with an amount\") { let(:amount) { 3 } }\n",
    "spec/tax_spec.rb": <<~RUBY,
      RSpec.describe(Tax) do
        include_context("with an amount")

        it("doubles the amount") { expect(Tax.of(amount)).to eq(amount * 2) }
      end
    RUBY
  }.freeze
  private_constant(:SHOP)

  # The first run, and the run after a change to the file of the context.
  def runs
    Dir.mktmpdir("pym-rspec-home-") do |home|
      env = RSpecEnvironment.free(home)
      in_project(SHOP) do |root, beats|
        first = incremental(root, beats, env)
        context = File.join(root, "spec", "amount_context_spec.rb")
        File.write(context, File.read(context).sub("3", "4"))
        [first, incremental(root, beats, env)]
      end
    end
  end

  def test_a_change_to_a_spec_file_that_defines_no_example_runs_every_red_rabbit_through_the_poka_yokes_again
    first, second = runs

    assert_equal([[], first.statuses.keys], [second.reused, second.statuses.keys])
    assert_match(/: the files that the poka-yokes loaded changed since the verification of /, second.err)
  end
end
