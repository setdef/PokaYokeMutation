# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation/fork_per_run"

module PokaYokeMutation
  # Checks that the adapter that forks gives the fork parent the advice that it
  # was given for the project's test runner, for a parent that loads no tests
  # in time, so that a project with one test runner isn't told to check the
  # helper of another.
  class ForkPerRunAdviceTest < Minitest::Test
    parallelize_me!

    class Parent
      attr_reader :given

      def await_ready(*seconds, **keywords)
        @given = [seconds, keywords]
      end

      def stop
        nil
      end
    end
    private_constant(:Parent)

    class Advice
      def slow_load_advice(test_runner)
        "Advice for #{test_runner}."
      end
    end
    private_constant(:Advice)

    def advice_for(test_runner)
      parent = Parent.new
      launch = -> (_recipe, _reuse) { parent }
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner:)
      Orchestrator::Isolation::ForkPerRun.new("/cache", "/project", launch, advice: Advice.new).start(config)
      parent.given
    end

    def test_the_parent_is_given_the_advice_for_the_test_runner_of_the_project
      assert_equal([[], { advice: "Advice for minitest." }], advice_for("minitest"))
      assert_equal([[], { advice: "Advice for rspec." }], advice_for("rspec"))
    end
  end
end
