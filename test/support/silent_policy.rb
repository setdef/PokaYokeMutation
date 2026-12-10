# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/policy"
require "pym/orchestrator/log"
require "stringio"

module PokaYokeMutation
  # A policy for a walk whose warnings the test doesn't read.
  module ::SilentPolicy
    def self.of(**)
      Orchestrator::LanguageConstructs::ErrorSimulator::Policy.new(log: Orchestrator::Log.new(StringIO.new), **)
    end
  end
end
