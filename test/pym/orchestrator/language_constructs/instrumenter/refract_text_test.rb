# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  class RefractTextTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    parallelize_me!

    def test_a_node_is_written_as_refract_writes_it
      node = Prism.parse("a+b\n").value.statements.body.first

      assert_equal("a.+(b)", Instrumenter::RefractText.new(node).to_s)
    end

    def test_an_endless_range_gets_a_pair_of_parentheses_each_time_it_is_written
      node = Prism.parse("s[2..]\n").value.statements.body.first
      written = Instrumenter::RefractText.new(node).to_s
      again = Prism.parse(written).value.statements.body.first

      assert_equal(["s.[](((2..)))", "s.[]((((2..))))"], [written, Instrumenter::RefractText.new(again).to_s])
    end
  end
end
