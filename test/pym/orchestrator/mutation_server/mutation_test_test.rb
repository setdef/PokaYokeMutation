# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/mutation_server/mutation_test"

module PokaYokeMutation
  # Checks what `mutationTest` hands the runs, and what it answers.
  class MutationServerMutationTestTest < Minitest::Test
    parallelize_me!

    # Stands in for the runs: records what it was given.
    class Runs
      attr_reader :given

      def verify(config, target, reporters)
        @given = [config, target, reporters]
      end
    end

    # Stands in for the configuration and the client.
    Stand = Data.define(:root) do
      def read
        :config
      end

      def listeners
        [:progress]
      end
    end
    private_constant(:Stand)

    def test_it_runs_the_target_of_the_request_with_the_clients_listeners_and_answers_with_no_result
      runs = Runs.new
      stand = Stand.new("/shop")
      answer = Orchestrator::MutationServer::MutationTest.new(stand, runs, stand).call({ files: [{ path: "lib/" }] })
      config, target, reporters = runs.given

      assert_equal(
        [{ files: {} }, :config, [File.absolute_path("lib", "/shop")], [:progress]],
        [answer, config, target.areas.map(&:place), reporters]
      )
    end
  end
end
