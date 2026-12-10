# frozen_string_literal: true

require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation/fresh_processes"
require_relative("../../../support/testing")

module PokaYokeMutation
  # When a fresh process's result arrives, and when its slot frees: as soon as
  # the process ends, while a run that started before it, and whose time ends
  # before its own, goes on. Real processes, of the isolation contract's
  # sample project, with a test that naps added to it, so that a run is still
  # testing when the hanging run's deadline is the soonest.
  class FreshProcessesOrderTest < Minitest::Test
    Configure = Orchestrator::Configure
    private_constant(:Configure)

    parallelize_me!

    NAPS = <<~RUBY
      require "test_helper"

      class IsolationSampleTest < Minitest::Test
        def test_naps
          sleep(0.5)
        end
      end
    RUBY
    private_constant(:NAPS)

    def test_a_run_that_ends_while_an_earlier_run_goes_on_lands_and_frees_its_slot_at_once
      ids = Testing::IsolationContract::SampleProject.open(static: true) do |sample|
        Testing::IsolationContract::SampleProject.write(File.join(sample.root, "test", "naps_test.rb"), NAPS)
        # The hanging run's time ends before the others', and each other run
        # ends while it hangs.
        first_two(sample, [sample.run(10, :hangs, timeout_ms: 20_000), sample.run(11, :naps), sample.run(12, :naps)])
      end

      assert_equal([11, 12], ids)
    end

    private def first_two(sample, runs)
      adapter = UnbundledIsolations.fresh(sample.cache, sample.root)
      adapter.start(Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 2))
      ids = []
      adapter.run_all(runs) { |result| raise(StopIteration) if (ids << result.red_rabbit.id).size == 2 }
    rescue StopIteration
      ids
    ensure
      adapter&.stop
    end
  end
end
