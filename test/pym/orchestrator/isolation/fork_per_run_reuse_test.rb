# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/test_runner_advice"

module PokaYokeMutation
  # Checks that the adapter that forks starts the fork parent with the limit on
  # its workers that the configuration gives, so that each worker runs at most
  # that many red rabbit tests.
  class ForkPerRunReuseTest < Minitest::Test
    parallelize_me!

    # A fork parent that is ready at once.
    class Parent
      def await_ready(**)
        nil
      end

      def stop
        nil
      end
    end
    private_constant(:Parent)

    def limit_given(**)
      given = nil
      launch = -> (_recipe, reuse) { (given = reuse) && Parent.new }
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", **)
      Orchestrator::Isolation::ForkPerRun.new("/cache", "/project", launch, advice: Orchestrator::TestRunnerAdvice).start(config)
      given
    end

    def test_the_parent_gets_the_limit_of_the_configuration_and_one_without_it
      limits = [limit_given, limit_given(max_test_runner_reuse: 3), limit_given(max_test_runner_reuse: 0)]

      assert_equal([1, 3, 0], limits)
    end
  end
end
