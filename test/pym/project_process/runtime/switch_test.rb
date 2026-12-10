# frozen_string_literal: true

require_relative("../../../support/running_syntax")
require_relative("../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/runtime_process")

module PokaYokeMutation
  # Checks that the switches the instrumenter writes work against the runtime,
  # in a process that loads the runtime and not the instrumenter.
  class SwitchTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    include RuntimeProcess

    parallelize_me!

    SOURCE = "def total(a, b) = a + b\np total(2, 3)\n"
    private_constant(:SOURCE)

    def red_rabbit(id, offsets, replacement)
      SharedKernel::Verification::RedRabbit.new(
        id:,
        file: "lib/invoice.rb",
        construct_name: "ArithmeticOperator",
        start_offset: offsets.begin,
        end_offset: offsets.end,
        replacement:
      )
    end

    # The source with red rabbit 7, which turns the + into a -, and red rabbits
    # 8 and 9, which replace a + b with 0 and with 1, so that one site has
    # several.
    def instrumented
      red_rabbits = [red_rabbit(7, 20...21, "-"), red_rabbit(8, 18...23, "0"), red_rabbit(9, 18...23, "1")]
      Instrumenter.new(SOURCE, Instrumenter::Parsing::Pool.new(1, RunningSyntax::SYNTAX)).instrument(red_rabbits).source
    end

    def program
      "require 'pym/project_process/runtime'\n#{instrumented}" \
        "module PokaYokeMutation; p ProjectProcess::Runtime::RECORDER.static.to_a.sort; end\n"
    end

    def test_with_no_red_rabbit_active_the_original_runs_and_each_switch_records_its_hits
      assert_equal(["5\n[7, 8, 9]\n", []], run_program(program))
    end

    def test_with_a_red_rabbit_active_its_text_runs_and_no_hit_is_recorded
      outputs = %w[7 8 9].map { |id| run_program(program, { PYM_ACTIVE_RED_RABBIT: id }).first }

      assert_equal(["-1\n[]\n", "0\n[]\n", "1\n[]\n"], outputs)
    end
  end
end
