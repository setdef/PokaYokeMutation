# frozen_string_literal: true

require_relative("../../configure/config")
require_relative("../../configure/reporter_names")
require_relative("../../configure/test_runner_choice")
require_relative("../../configure/types")
require_relative("answers")
require_relative("defaults")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Choosing
          ADVICE = " Pass --test-runner minitest or --test-runner rspec."
          private_constant(:ADVICE)

          def initialize(root, options)
            @root = root
            @options = options
          end

          def defaults
            Defaults.new(
              Configure::TestRunnerChoice.new(@root, remedy: ADVICE),
              Configure::Types.strings(Configure::Config::DEFAULTS[:reporters])
            )
          end

          def answers(strategy)
            checked
            Answers.new(test_runner: test_runner(strategy), reporters: reporters(strategy))
          end

          private def test_runner(strategy)
            @options.key?("testRunner") ? String(@options["testRunner"]) : strategy.test_runner
          end

          private def reporters(strategy)
            @options.key?("reporters") ? Configure::ReporterNames.of(@options["reporters"]) : strategy.reporters
          end

          private def checked
            return if @options.empty?

            # Checking a flag's value loads Prism, which `pym init` with no flag, `pym --version`,
            # and `pym help` never need.
            require_relative("checks")
            Checks.new(@root, @options).call
          end
        end
      end
    end
  end
end
