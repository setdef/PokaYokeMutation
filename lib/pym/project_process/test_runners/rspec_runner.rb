# frozen_string_literal: true

require_relative "root"
require_relative "rspec_runner/catalog"
require_relative "rspec_runner/non_example_failure"
require_relative "sequence"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        def initialize(root, args: [], files: nil)
          @root = Root.new(root)
          @args = args
          @files = files
        end

        def load_poka_yokes
          catalog.poka_yokes
        end

        def loaded_files
          catalog.loaded_files
        end

        def run(poka_yoke_ids, bail:, observer:)
          chosen = catalog.chosen(poka_yoke_ids)
          # The suite's hooks run once around the chosen examples, as they run
          # once around a run of the rspec command.
          results = ::RSpec.configuration.with_suite_hooks { Sequence.run(chosen, bail:, observer:) }
          NonExampleFailure.check(NonExampleFailure::RUNNING)
          results
        end

        private def catalog
          @catalog ||= Catalog.load(@root, @args, spec_files)
        end

        private def spec_files
          patterns = @files
          @root.files(patterns) if patterns
        end
      end
    end
  end
end
