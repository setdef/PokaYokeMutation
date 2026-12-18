# frozen_string_literal: true

require_relative("../../../../support/running_syntax")
require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # The room that a caller gives the instrumenter says around which nodes a
  # switch may go, and the instrumenter's two steps, the outcomes and the
  # splice, give what instrument gives.
  class InstrumenterRoomTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:Instrumenter, :RedRabbit)

    parallelize_me!

    POOL = Instrumenter::Parsing::Pool.new(1, RunningSyntax::SYNTAX)
    SOURCE = "total = a + b * c\n"
    private_constant(:POOL, :SOURCE)

    def red_rabbit(id, start_offset, end_offset, replacement)
      RedRabbit.new(id:, file: "lib/invoice.rb", construct_name: "Case", start_offset:, end_offset:, replacement:)
    end

    # The red rabbit empties the method's body, whose statements come first and
    # the def second.
    def test_a_switch_goes_on_the_def_when_the_room_refuses_the_statements_of_its_body
      source = "def f\n  a\n  b\nend\n"
      room = -> (location) { location.start_offset.zero? }
      result = Instrumenter.new(source, POOL, room).instrument([red_rabbit(1, 8, 13, "nil")])

      switch = "(::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (def f"

      assert_equal([[], 0], [result.skipped, result.source.index(switch)])
    end

    # The innermost node that can hold the switch is b * c. A node around it
    # isn't tried, as for a node that can't hold one.
    def test_a_red_rabbit_gets_no_switch_when_the_room_refuses_the_innermost_node_that_can_hold_one
      room = -> (location) { location.start_offset != 12 }
      result = Instrumenter.new(SOURCE, POOL, room).instrument([red_rabbit(1, 12, 17, "b / c")])

      assert_equal([SOURCE, [:no_switch_site]], [result.source, result.skipped.map(&:reason)])
    end

    def test_the_outcomes_spliced_give_the_instrumented_source
      instrumenter = Instrumenter.new(SOURCE, POOL)
      red_rabbits = [red_rabbit(1, 8, 17, "a - b * c"), red_rabbit(2, 12, 17, "b / c")]

      spliced = instrumenter.spliced(instrumenter.outcomes(red_rabbits).map(&:site))

      assert_equal(instrumenter.instrument(red_rabbits).source, spliced)
    end
  end
end
