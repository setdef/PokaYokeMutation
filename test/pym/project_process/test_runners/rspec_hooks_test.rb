# frozen_string_literal: true

require_relative("../../../support/rspec_project")
require "pym/project_process/runtime/recorder"

module PokaYokeMutation
  # How the RSpec adapter runs an example inside the groups around it, and
  # where the hits of each kind of hook land, with small projects loaded into
  # this process. Each project's groups have descriptions of their own,
  # because every group stays defined here.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class RSpecHooksTest < Minitest::Test
    include RSpecProject

    # The recorder that the projects' hooks and examples record hits in.
    HITS = Struct.new(:recorder).new
    public_constant(:HITS)

    HITS_BY_HOOK = { "spec/hits_spec.rb": <<~RUBY }.freeze
      RSpec.describe "Hits" do
        before(:context) { (module ::PokaYokeMutation; RSpecHooksTest::HITS; end).recorder.record([1]) }
        after(:context) { (module ::PokaYokeMutation; RSpecHooksTest::HITS; end).recorder.record([2]) }
        around do |example|
          (module ::PokaYokeMutation; RSpecHooksTest::HITS; end).recorder.record([3])
          example.run
        end
        before { (module ::PokaYokeMutation; RSpecHooksTest::HITS; end).recorder.record([4]) }
        it("hits") { (module ::PokaYokeMutation; RSpecHooksTest::HITS; end).recorder.record([5]) }
      end
    RUBY
    NESTED = { "spec/nested_spec.rb": <<~RUBY }.freeze
      RSpec.describe "Nested" do
        before(:context) { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:outer) }
        it("outer") { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:outer_example) }

        describe "first" do
          before(:context) { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:first) }
          it("inner") { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:first_example) }
        end

        describe "second" do
          before(:context) { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:second) }
          it("inner") { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:second_example) }
        end
      end
    RUBY
    private_constant(:HITS_BY_HOOK, :NESTED)

    def test_context_hooks_hit_outside_the_poka_yoke_and_the_examples_own_hooks_inside_it
      HITS.recorder = recorder = ProjectProcess::Runtime::Recorder.new
      runner = loaded(HITS_BY_HOOK)
      runner.run([id_of(runner, "Hits hits")], bail: false, observer: recorder)

      assert_equal([1, 2].to_set, recorder.static)
      assert_equal([[3, 4, 5].to_set], recorder.poka_yokes.values)
    end

    def test_each_chosen_example_runs_inside_the_context_hooks_of_its_own_groups_only
      runner = loaded(NESTED)
      Testing::SampleRuns.take
      run_named(runner, "Nested second inner", "Nested outer")

      assert_equal(%i[outer second second_example outer outer_example], Testing::SampleRuns.take)
    end
  end
end
