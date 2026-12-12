# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/symbol_literal"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  # The symbols that SymbolLiteral's errors leave alone, and the ones beside
  # them that keep their red rabbits.
  class SymbolLiteralSitesTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    DEFINED_NAMES = [
      "private_constant :RATE",
      "public_constant(:RATE)",
      "private :total, :tax",
      "protected :total",
      "public :total",
      "module_function :total",
      "private_class_method :build",
      "public_class_method :build",
      "undef_method :total",
      "remove_method :total",
      "private %i[total tax]",
      "private(*%i[total tax])",
      "private [:total]",
      "Invoice.private_constant :RATE",
    ].freeze
    private_constant(:DEFINED_NAMES)

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::SymbolLiteral
    end

    def test_a_symbol_that_is_already_pym_was_here_gets_no_red_rabbit
      sources = [":pym_was_here", "{ pym_was_here: 1 }", "%i[pym_was_here]", ':"pym_was_here"']

      assert_empty(sources.flat_map { |source| changed(source) })
    end

    def test_a_name_that_is_already_pym_was_here_of_its_kind_gets_no_red_rabbit
      sources = [":@pym_was_here", ":@@pym_was_here", ":$pym_was_here", ":PymWasHere", "{ PymWasHere: 1 }"]

      assert_empty(sources.flat_map { |source| changed(source) })
    end

    def test_a_name_that_a_call_as_the_file_loads_needs_defined_gets_no_red_rabbit
      assert_empty(DEFINED_NAMES.flat_map { |source| edits("class Invoice\n  #{source}\nend\n") })
    end

    def test_the_old_name_in_alias_and_alias_method_and_a_name_in_undef_get_no_red_rabbit
      source = "class Invoice\n  alias sum total\n  alias_method :net, :total\n  undef tax, :fee\nend\n"

      assert_equal(["pym_was_here", ":pym_was_here"], replacements(source))
    end

    def test_a_name_at_such_a_call_in_a_method_or_block_gets_its_red_rabbit
      sources = ["def hide = private(:total)", "included { private_constant :RATE }", "-> { undef_method :total }"]

      expected = [":pym_was_here", ":PymWasHere", ":pym_was_here"]

      assert_equal(expected, sources.flat_map { |source| replacements(source) })
    end

    def test_a_name_given_to_another_call_inside_a_visibility_call_gets_its_red_rabbit
      assert_equal([":pym_was_here"], replacements("class Invoice\n  private attr_reader :total\nend\n"))
    end

    def test_makes_no_red_rabbit_of_a_node_that_is_not_a_symbol_literal
      assert_empty(edits("def f(at:, by: 1) = at\n\"open\"\nalias $new $old\n"))
    end
  end
end
