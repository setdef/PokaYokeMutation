# frozen_string_literal: true

require_relative("../../../support/rspec_project")

# What the RSpec adapter loads in a project process of its own, run from the
# project's root as a project process runs, and how it reads the project's
# options there. Each case changes RSpec's configuration for good, so each
# runs in a process of its own.
class RSpecProcessTest < Minitest::Test
  include RSpecProject

  parallelize_me!

  # A project with RSpec's usual layout, whose .rspec requires its helper,
  # and whose spec files rely on that.
  USUAL = {
    ".rspec": "--require spec_helper\n",
    "spec/spec_helper.rb": "HELPED = true\n",
    "spec/cart_spec.rb": "RSpec.describe('Cart') { it('totals') { raise unless HELPED } }\n",
    "spec/shop/discount_spec.rb": <<~RUBY,
      RSpec.describe "Discount" do
        it("rates") { nil }
        it("is slow", :slow) { nil }
      end
    RUBY
  }.freeze
  USUAL_IDS = %w[./spec/cart_spec.rb[1:1] ./spec/shop/discount_spec.rb[1:1] ./spec/shop/discount_spec.rb[1:2]].freeze
  ELSEWHERE = {
    ".rspec": "--default-path checks\n",
    "checks/a_spec.rb": "RSpec.describe('A') { it('b') { nil } }\n",
  }.freeze
  LISTED = "module PokaYokeMutation; " \
    "puts(ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd).load_poka_yokes.map(&:id)); end"
  private_constant(:ELSEWHERE, :LISTED, :USUAL, :USUAL_IDS)

  def test_the_adapter_loads_no_rspec_until_it_loads_the_poka_yokes
    output, = run_in(minitest_project(USUAL), <<~RUBY)
      module PokaYokeMutation
        puts(defined?(RSpec).inspect)
        ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd).load_poka_yokes
        puts(defined?(RSpec).inspect)
      end
    RUBY

    assert_equal(["nil", '"constant"'], output.lines(chomp: true))
  end

  def test_two_processes_list_the_same_poka_yokes_from_the_default_path_with_the_options_of_dot_rspec
    root = minitest_project(USUAL)
    first, second = Array.new(2) { run_in(root, LISTED).first }

    assert_equal(first, second)
    assert_equal(USUAL_IDS, first.lines(chomp: true))
  end

  def test_the_arguments_and_spec_opts_choose_the_examples_as_they_choose_them_for_the_rspec_command
    runner = "module PokaYokeMutation; ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd, args: ['spec/shop']); end"
    listing = "puts((#{runner}).load_poka_yokes.map(&:name))"
    output, = run_in(minitest_project(USUAL), listing, { SPEC_OPTS: "--tag ~slow" })

    assert_equal("Discount rates\n", output)
  end

  def test_the_default_path_that_dot_rspec_sets_holds_the_spec_files
    output, = run_in(minitest_project(ELSEWHERE), LISTED)

    assert_equal("./checks/a_spec.rb[1:1]\n", output)
  end

  def test_a_spec_file_that_raises_while_it_loads_raises_a_non_example_failure
    root = minitest_project("spec/broken_spec.rb": "raise('Raised while loading.')\n")
    output, errors = run_in(root, <<~RUBY)
      begin
        module PokaYokeMutation; ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd).load_poka_yokes; end
      rescue (module PokaYokeMutation; ProjectProcess::TestRunners::RSpecRunner::NonExampleFailure; end) => error
        puts(error.message)
      end
    RUBY

    assert_includes(output, "outside any example while it loaded the spec files")
    assert_includes(errors.join, "Raised while loading.")
  end
end
