# frozen_string_literal: true

require_relative "isolation_contract/cleanup"
require_relative "isolation_contract/crashes"
require_relative "isolation_contract/pulses"
require_relative "isolation_contract/state"
require_relative "isolation_contract/statuses"

module PokaYokeMutation
  module Testing
    # The tests that every adapter of the `PokaYokeMutation::_Isolation` port passes. A test
    # class includes it and defines `isolation_under_test(cache, root, pulse)`, a new
    # adapter, not yet started, that waits on the pulse, for the sample project in
    # `root` whose instrumented source is in the cache at `cache`, and
    # `runs_static_red_rabbits?`, which says whether the contract gives the adapter
    # static runs or runtime runs.
    #
    # Each test writes a sample Minitest project to a new folder, with the cache of
    # its one instrumented file, and runs real red rabbit tests of it through the
    # adapter, in real processes. The project's test helper requires `minitest`, so
    # the test process's environment has to let a new Ruby process load Minitest,
    # as `bundle exec` does.
    #
    # The contract checks that a poka-yoke that fails rejects the red rabbit, that a
    # red rabbit whose poka-yokes pass is falsely accepted, that a red rabbit test
    # stops at its first failure, and that one past its time limit gets the status
    # `Timeout`. It checks that a poka-yoke that failed still rejects the red rabbit
    # when its process crashes after the failure, whether it exits or a signal ends it, and
    # that a process that exits before any result is a `RuntimeError`. It checks
    # that a run which changes a global, a constant's contents, a class variable,
    # or an environment variable, or which defines a constant, leaves the next run
    # unchanged. It checks that the adapter calls its pulse while it waits for a
    # result, and no sooner than the pulse is due. And it checks that every process
    # the adapter started has ended when `stop` returns, or when the block given to
    # `run_all` raises.
    module IsolationContract
      include Statuses
      include Crashes
      include Pulses
      include State
      include Cleanup
    end
  end
end
