# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/clear_text/poka_yoke_outcomes"

module PokaYokeMutation
  # The test counts the work, which doesn't vary from one computer to the next, and
  # never the time.
  class PokaYokeOutcomesTest < Minitest::Test
    parallelize_me!

    class CountingRedRabbit
      attr_reader :reads

      def initialize(rejected_by, controls)
        @rejected_by = rejected_by
        @controls = controls
        @reads = 0
      end

      def rejected_by
        @reads += 1
        @rejected_by
      end

      def controls
        @reads += 1
        @controls
      end
    end
    private_constant(:CountingRedRabbit)

    def test_counts_a_red_rabbit_once_for_each_time_it_names_the_poka_yoke
      red_rabbits = [CountingRedRabbit.new(%w[a a], %w[a b]), CountingRedRabbit.new(%w[b], [])]
      outcomes = Orchestrator::Reporters::ClearText::PokaYokeOutcomes.new(red_rabbits)
      outcome = Orchestrator::Reporters::ClearText::PokaYokeOutcomes::Outcome

      expected = [[2, 1], [1, 1], [0, 0]].map { |rejected, control_of| outcome.new(rejected:, control_of:) }

      assert_equal(expected, %w[a b c].map { |id| outcomes.of(id) })
    end

    def test_reads_each_red_rabbit_a_fixed_number_of_times_however_many_poka_yokes_it_reports
      red_rabbits = Array.new(4) { CountingRedRabbit.new(%w[a], %w[a b]) }
      outcomes = Orchestrator::Reporters::ClearText::PokaYokeOutcomes.new(red_rabbits)

      %w[a b c d e].each { |id| outcomes.of(id) }

      assert_equal([2] * 4, red_rabbits.map(&:reads))
    end
  end
end
