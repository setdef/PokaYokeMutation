# frozen_string_literal: true

require_relative "held_back"
require_relative "slowdown"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Schedule
        def initialize(isolation, slowdown)
          @isolation = isolation
          @slowdown = slowdown
        end

        def run_all(runs, &)
          held = HeldBack.new(runs)
          @isolation.run_all(runs) { |result| yield(result) unless held.hold?(result) }
          again(held.runs, &)
        end

        private def again(runs, &)
          return if runs.empty?

          factor = @slowdown.measured(@isolation, runs)
          factor ? beside(runs, factor, &) : alone(runs, &)
        end

        private def beside(runs, factor, &)
          @isolation.run_all(runs.map { |run| Slowdown.scaled(run, factor) }, &)
        end

        private def alone(runs, &)
          # With no slowdown measured, each red rabbit test has the machine to
          # itself, as the green rabbit test that its time limit comes from had.
          runs.each { |run| @isolation.run_all([run], &) }
        end
      end
    end
  end
end
