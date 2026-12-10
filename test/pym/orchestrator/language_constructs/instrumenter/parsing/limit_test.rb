# frozen_string_literal: true

require_relative("../../../../../support/running_syntax")
require_relative("../../../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/language_constructs/instrumenter/parsing/limit"

module PokaYokeMutation
  # This class runs serially because its tests replace `Process.clock_gettime`, which every thread shares.
  class ParsingLimitTest < Minitest::Test
    Limit = Orchestrator::LanguageConstructs::Instrumenter::Parsing::Limit
    SOURCE = "x = 1\n"
    private_constant(:Limit, :SOURCE)

    # A syntax that records each source it is asked to parse.
    class RecordingSyntax
      attr_reader :parsed

      def initialize
        @parsed = []
      end

      def parse(source)
        @parsed << source
      end
    end
    private_constant(:RecordingSyntax)

    def limit_for_a_parse_of(seconds)
      ticks = [10.0, seconds + 10.0].each
      Process.stub(:clock_gettime, -> (*) { ticks.next }) { Limit.seconds(SOURCE, RunningSyntax::SYNTAX) }
    end

    def test_a_parse_that_takes_little_time_gets_a_floor_of_thirty_seconds
      assert_in_delta(30.0, limit_for_a_parse_of(0.01))
    end

    def test_a_parse_that_takes_long_gets_a_hundred_times_its_time
      assert_in_delta(250.0, limit_for_a_parse_of(2.5))
    end

    def test_it_parses_the_source_once
      syntax = RecordingSyntax.new
      Limit.seconds(SOURCE, syntax)

      assert_equal([SOURCE], syntax.parsed)
    end
  end
end
