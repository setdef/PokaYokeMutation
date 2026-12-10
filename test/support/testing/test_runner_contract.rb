# frozen_string_literal: true

require_relative("../../test_helper")
require_relative "test_runner_contract/bail"
require_relative "test_runner_contract/listing"
require_relative "test_runner_contract/results"
require_relative "test_runner_contract/running"

module PokaYokeMutation
  module Testing
    # The tests that every adapter of the `PokaYokeMutation::SharedKernel::Protocol::_TestRunner` port passes. A test
    # class includes it and defines `runner_under_test`, the adapter for a project
    # whose suite is the sample suite, and `sample_poka_yoke_ids`, the ID of each test of
    # the sample suite keyed by its role in `ROLES`.
    #
    # The sample suite is a suite of four tests, written for the adapter's
    # framework, one for each role: `:passes` passes, `:fails` fails an assertion
    # whose message is `FAILURE`, `:errors` raises an error whose message is
    # `ERROR` outside any assertion, and `:skips` skips. Each test first calls
    # `SampleRuns.ran` with its role, so the contract can tell which tests really
    # ran, and in what order.
    #
    # The contract checks that `load_poka_yokes` lists every sample test and runs none,
    # and that `run` runs each chosen test exactly once, in order, runs no other
    # test, tells the observer before and after each test, gives each the right
    # status and message, stops after the first failure when `bail` is true, and
    # refuses an unknown ID before it runs anything. A poka-yoke that never runs but
    # counts as passed would leave a red rabbit falsely accepted that it would have
    # rejected, so
    # most checks count the sample suite's calls to `ran`, not only the results.
    #
    # The contract runs the sample suite in the test process, so the adapter loads
    # the suite there once, and the suite's tests stay defined there.
    module TestRunnerContract
      FAILURE = "The sample test failed this assertion."
      ERROR = "The sample test raised this error outside any assertion."
      ROLES = %i[passes fails errors skips].freeze
      public_constant(:FAILURE, :ERROR, :ROLES)

      include Listing
      include Running
      include Results
      include Bail
    end
  end
end
