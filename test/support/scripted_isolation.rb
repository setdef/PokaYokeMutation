# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/red_rabbit_result"

module PokaYokeMutation
  # Stands in for an isolation adapter in the tests of the pipeline's
  # schedule: records the red rabbits' IDs and the time limits of each call of
  # `run_all`, and gives each red rabbit test the next status that `statuses`
  # holds for its red rabbit, so the tests script the results without running
  # anything. A status such as `"FalselyAccepted 9000"` gives the red rabbit
  # test that duration in
  # milliseconds as well.
  class ::ScriptedIsolation
    attr_reader :calls, :limits

    def initialize(statuses)
      @statuses = statuses
      @calls = []
      @limits = []
    end

    def run_all(runs)
      @calls << runs.map { |run| run.red_rabbit.id }
      @limits << runs.map(&:timeout_ms)
      runs.each { |run| yield(result(run)) }
    end

    private def result(run)
      status, duration = @statuses[run.red_rabbit.id].shift.split
      Orchestrator::RedRabbitResult.unrun(run.red_rabbit, status).with(duration_ms: duration && Float(duration))
    end
  end
end
