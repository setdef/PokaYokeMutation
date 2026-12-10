# frozen_string_literal: true

require_relative("../../../support/minitest_project")
require "tmpdir"

module PokaYokeMutation
  # The test runner contract, against the Minitest adapter and a sample suite
  # loaded into this process once.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MinitestRunnerContractTest < Minitest::Test
    include Testing::TestRunnerContract

    SAMPLE = <<~RUBY
      class ContractSampleTest < Minitest::Test
        Runs = (module ::PokaYokeMutation; Testing::SampleRuns; end)
        Contract = (module ::PokaYokeMutation; Testing::TestRunnerContract; end)

        def test_passes
          Runs.ran(:passes)
        end

        def test_fails
          Runs.ran(:fails)
          flunk(Contract::FAILURE)
        end

        def test_errors
          Runs.ran(:errors)
          raise(Contract::ERROR)
        end

        def test_skips
          Runs.ran(:skips)
          skip
        end
      end
    RUBY
    IDS = Testing::TestRunnerContract::ROLES.to_h { |role| [role, "ContractSampleTest#test_#{role}"] }
    IDS.freeze

    # The adapter, built and loaded the first time a test asks for it. A test
    # file loads once in a process, so every test shares the one adapter.
    class Sample
      def runner
        @runner ||= Dir.mktmpdir do |root|
          FileUtils.mkdir_p(File.join(root, "test"))
          File.write(File.join(root, "test", "contract_sample_test.rb"), SAMPLE)
          ProjectProcess::TestRunners::MinitestRunner.new(root).tap(&:load_poka_yokes)
        end
      end
    end
    RUNNER = Sample.new
    private_constant(:IDS, :RUNNER, :SAMPLE, :Sample)

    def runner_under_test
      RUNNER.runner
    end

    def sample_poka_yoke_ids
      IDS
    end

    def test_the_sample_suite_lists_one_poka_yoke_for_each_role
      ids = runner_under_test.load_poka_yokes.map(&:id)

      assert_equal(IDS.values.to_set, ids.grep(/\AContractSampleTest#/).to_set)
    end
  end
end
