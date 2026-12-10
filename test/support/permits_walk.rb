# frozen_string_literal: true

require_relative("../test_helper")
require_relative("silent_policy")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require_relative("fake_construct_errors")

module PokaYokeMutation
  # Helpers for the tests that walk a file with permit comments in it.
  module ::PermitsWalk
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    def integers(name, to)
      FakeConstructErrors.new(name) do |node, _ancestors|
        node.is_a?(Prism::IntegerNode) ? [ErrorSimulator::Edit.over(node.location, to)] : []
      end
    end

    # The errors of a language construct that remove each call.
    CALLS = FakeConstructErrors.new("Calls") do |node, _ancestors|
      node.is_a?(Prism::CallNode) ? [ErrorSimulator::Edit.over(node.location, "nil")] : []
    end
    private_constant(:CALLS)

    def nines
      integers("Nines", "9")
    end

    def walk(source, *simulated_errors, policy: SilentPolicy.of, **)
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      ErrorSimulator::Walk.new(parsed, simulated_errors:, policy:, **)
    end

    def live(source, *simulated_errors)
      walk(source, *(simulated_errors.empty? ? [nines] : simulated_errors)).red_rabbits.map do |red_rabbit|
        source.byteslice(red_rabbit.start_offset, 1)
      end
    end

    def ignored(source, *simulated_errors)
      walk(source, *(simulated_errors.empty? ? [nines] : simulated_errors)).ignored.map do |result|
        [source.byteslice(result.red_rabbit.start_offset, 1), result.reason]
      end
    end
  end
end
