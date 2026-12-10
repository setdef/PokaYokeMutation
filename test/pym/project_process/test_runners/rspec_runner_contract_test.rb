# frozen_string_literal: true

require_relative("../../../support/rspec_project")
require "tmpdir"

module PokaYokeMutation
  # The test runner contract, against the RSpec adapter and a sample suite
  # loaded into this process once.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class RSpecRunnerContractTest < Minitest::Test
    include Testing::TestRunnerContract

    # RSpec fails an example on any exception, as it fails one on
    # rspec-expectations' ExpectationNotMetError. The sample needs only
    # rspec-core, so its failed assertion is Minitest's.
    SAMPLE = <<~RUBY
      RSpec.describe "ContractSample" do
        it("passes") { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:passes) }

        it("fails") do
          (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:fails)
          raise(Minitest::Assertion, (module ::PokaYokeMutation; Testing::TestRunnerContract::FAILURE; end))
        end

        it("errors") do
          (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:errors)
          raise((module ::PokaYokeMutation; Testing::TestRunnerContract::ERROR; end))
        end

        it("skips") do
          (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:skips)
          skip
        end
      end
    RUBY

    # The adapter, built and loaded the first time a test asks for it. A test
    # file loads once in a process, so every test shares the one adapter.
    class Sample
      def runner
        @runner ||= Dir.mktmpdir do |root|
          spec = File.join(root, "spec")
          FileUtils.mkdir_p(spec)
          File.write(File.join(spec, "contract_sample_spec.rb"), SAMPLE)
          ProjectProcess::TestRunners::RSpecRunner.new(root, args: [spec]).tap(&:load_poka_yokes)
        end
      end

      def ids
        @ids ||= runner.load_poka_yokes.to_h { |poka_yoke| [poka_yoke.name, poka_yoke.id] }
      end
    end
    RUNNER = Sample.new
    private_constant(:RUNNER, :SAMPLE, :Sample)

    def runner_under_test
      RUNNER.runner
    end

    def sample_poka_yoke_ids
      Testing::TestRunnerContract::ROLES.to_h { |role| [role, RUNNER.ids["ContractSample #{role}"]] }
    end

    def test_the_sample_suite_lists_one_poka_yoke_for_each_role
      names = runner_under_test.load_poka_yokes.map(&:name).grep(/\AContractSample /)

      assert_equal(%w[passes fails errors skips].map { |role| "ContractSample #{role}" }, names)
    end
  end
end
