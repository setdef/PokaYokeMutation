# frozen_string_literal: true

require_relative "testing/config_source_contract"
require_relative "testing/isolation_contract"
require_relative "testing/observer"
require_relative "testing/reporter_contract"
require_relative "testing/sample_runs"
require_relative "testing/test_runner_contract"

module PokaYokeMutation
  # The contract tests, and what they share with other tests of the suite. Each
  # port of `docs/contributors/design/architecture.md#the-ports` has a module
  # of tests that every adapter of the gem passes: a test class includes it and
  # defines the methods it needs to build the adapter under test.
  #
  # - `TestRunnerContract` checks an adapter of `PokaYokeMutation::SharedKernel::Protocol::_TestRunner`.
  # - `ConfigSourceContract` checks an adapter of `PokaYokeMutation::Orchestrator::_ConfigSource`.
  # - `IsolationContract` checks an adapter of `PokaYokeMutation::_Isolation`.
  # - `ReporterContract` checks an adapter of `PokaYokeMutation::Orchestrator::_Reporter`.
  module Testing
  end
end
