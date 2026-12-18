# frozen_string_literal: true

require_relative("../../../support/testing")
require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")
require "pym/orchestrator/isolation/worker_limits"

module PokaYokeMutation
  # Workers started ahead that run many red rabbit tests in turn, against the
  # isolation contract's sample project, in real processes, on every system.
  # One red rabbit test runs at a time, with no worker ahead, and each process
  # that loads the sample's poka-yokes records its process ID in the project's
  # `pids` folder.
  class AheadWorkersTest < Minitest::Test
    include Testing::IsolationContract::Sample

    parallelize_me!

    Project = Testing::IsolationContract::SampleProject
    private_constant(:Project)

    def isolation_under_test(cache, root, pulse)
      UnbundledIsolations.ahead(cache, root, pulse, limits: Orchestrator::Isolation::WorkerLimits.new(1, @reuse))
    end

    def runs_static_red_rabbits?
      false
    end

    def worked(reuse)
      @reuse = reuse
      with_sample do |sample|
        statuses = isolated(sample, yield(sample)).transform_values(&:status)
        [statuses, Dir.children(File.join(sample.root, "pids")).size]
      end
    end

    def test_a_worker_without_a_limit_runs_every_red_rabbit_test_and_keeps_what_each_leaves
      statuses, processes = worked(0) { |sample| sample.state_batches.flatten }
      checks = Testing::IsolationContract::SampleSuite::CHECKS.values

      assert_equal([1, checks.to_h { |id| [id, "Rejected"] }], [processes, statuses.slice(*checks)])
    end

    def test_a_worker_ends_after_its_limit_and_another_runs_the_next_red_rabbit_test
      statuses, processes = worked(2) { |sample| sample.runs([7, 8, 9], :passes) }

      assert_equal([2, %w[FalselyAccepted]], [processes, statuses.values.uniq])
    end

    def test_a_red_rabbit_test_past_its_time_limit_ends_its_worker_and_the_next_runs_in_another
      statuses, processes = worked(0) do |sample|
        [sample.run(Project::HARMLESS, :hangs, timeout_ms: 500), *sample.runs([7, 8], :passes)]
      end

      assert_equal([2, %w[Timeout FalselyAccepted FalselyAccepted]], [processes, statuses.values])
    end
  end
end
