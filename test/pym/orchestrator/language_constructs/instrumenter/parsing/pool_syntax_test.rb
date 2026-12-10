# frozen_string_literal: true

require_relative("../../../../../support/parse_workers")
require_relative("../../../../../support/running_syntax")

module PokaYokeMutation
  # The pool's workers parse with the syntax that the pool was given, whether it
  # reads a whole script or a partial one, as the Ruby of an ERB template is.
  class ParsingPoolSyntaxTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    include ParseWorkers

    parallelize_me!

    # A plain red rabbit that yields at the top level parses only as a partial
    # script.
    def test_its_workers_parse_with_the_syntax_of_a_partial_script_when_the_pool_has_one
      partial = RunningSyntax::SYNTAX.with(script: :partial)
      yielding = plains(1).map { |plain| plain.with(red_rabbit: plain.red_rabbit.with(replacement: "yield")) } * 2
      verdicts = [RunningSyntax::SYNTAX, partial].map do |syntax|
        Instrumenter::Parsing::Pool.new(2, syntax, 1).open { |pool| pool.valid("x = 1\n", yielding) }
      end

      assert_equal([[false, false], [true, true]], verdicts)
    end
  end
end
