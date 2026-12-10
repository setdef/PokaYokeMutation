# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/events"
require_relative "sample_run"

module PokaYokeMutation
  module Testing
    module ReporterContract
      # The events of a verification that stopped after its first result: the sources read, the
      # green rabbit test, the
      # plan, one result of `SampleRun`, and `PokaYokeMutation::Orchestrator::Events::RunAborted`.
      module AbortedRun
        def self.events
          [*SampleRun.events.first(4), Orchestrator::Events::RunAborted.new(error: RuntimeError.new("boom"))]
        end
      end
    end
  end
end
