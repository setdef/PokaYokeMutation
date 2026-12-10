# frozen_string_literal: true

require_relative("../../../test_helper")
require_relative "../observer"
require_relative "../sample_runs"

module PokaYokeMutation
  module Testing
    module TestRunnerContract
      module Sample
        def setup
          super
          SampleRuns.take
        end

        private def ids(*roles)
          sample_poka_yoke_ids.slice(*roles).values
        end

        private def loaded_runner
          runner = runner_under_test
          runner.load_poka_yokes
          runner
        end

        private def run_roles(*roles, bail:)
          loaded_runner.run(ids(*roles), bail:, observer: Observer.new)
        end
      end
    end
  end
end
