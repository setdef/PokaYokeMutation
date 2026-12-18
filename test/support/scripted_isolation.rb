# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/red_rabbit_result"

module PokaYokeMutation
  # Stands in for an isolation adapter in the tests of the pipeline's
  # isolations: records the red rabbits' IDs of each call of `run_all`, and
  # gives each red rabbit test the next status that `statuses` holds for its red
  # rabbit, so the tests script the results without running anything.
  class ::ScriptedIsolation
    attr_reader :calls

    def initialize(statuses)
      @statuses = statuses
      @calls = []
    end

    def run_all(runs)
      @calls << runs.map { |run| run.red_rabbit.id }
      runs.each { |run| yield(Orchestrator::RedRabbitResult.unrun(run.red_rabbit, @statuses[run.red_rabbit.id].shift)) }
    end
  end
end
