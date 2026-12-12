# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/symbol_literal"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class SymbolLiteralTest < Minitest::Test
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

    def test_is_named_for_the_report
      assert_equal("SymbolLiteral", construct_errors.name)
    end

    def test_a_symbol_becomes_pym_was_here
      assert_equal(["status = :pym_was_here\n"], changed("status = :open\n"))
    end

    def test_a_quoted_or_percent_symbol_becomes_pym_was_here_with_a_colon
      sources = [':"paid in full"', "%s(open)", ":paid?", ":[]=", ":+"]

      assert_equal([":pym_was_here"] * 5, sources.flat_map { |source| replacements(source) })
    end

    def test_an_interpolated_symbol_becomes_pym_was_here
      assert_equal([":pym_was_here"], replacements(":\"status_\#{code}\""))
    end

    def test_a_hash_key_and_a_keyword_name_become_a_key_of_pym_was_here
      sources = ["{ status: 1 }", "notify(at: noon)", '{ "status": 1 }', "{ \"status_\#{code}\": 1 }"]

      assert_equal(["pym_was_here:"] * 4, sources.flat_map { |source| replacements(source) })
    end

    def test_a_key_after_a_colon_with_an_arrow_keeps_its_colon_in_front
      assert_equal(["{ :pym_was_here => 1 }"], changed("{ :status => 1 }"))
    end

    def test_a_key_that_stands_for_its_value_keeps_the_value
      assert_equal(
        ["{ pym_was_here: total }", "notify(pym_was_here: at)"],
        changed("{ total: }") + changed("notify(at:)")
      )
    end

    def test_a_key_of_a_pattern_that_binds_its_name_keeps_the_binding
      source = "case invoice\nin { total: } then total\nend\n"

      assert_equal(["case invoice\nin { pym_was_here: total } then total\nend\n"], changed(source))
    end

    def test_a_key_and_a_value_of_a_pattern
      assert_equal(["pym_was_here:", ":pym_was_here"], replacements("case invoice\nin { status: :open } then 1\nend\n"))
    end

    def test_a_word_of_a_symbol_array_becomes_the_bare_word
      assert_equal(["%i[pym_was_here edit]", "%i[show pym_was_here]"], changed("%i[show edit]"))
    end

    def test_an_interpolated_word_of_a_symbol_array_becomes_the_bare_word
      assert_equal(["%I[pym_was_here]"], changed("%I[status_\#{code}]"))
    end

    def test_a_bare_name_in_alias_and_undef_becomes_the_bare_word
      expected = [
        "def f\n  alias pym_was_here old\nend",
        "def f\n  alias new pym_was_here\nend",
        "def f\n  undef pym_was_here\nend",
]

      assert_equal(expected, changed("def f\n  alias new old\nend") + changed("def f\n  undef new\nend"))
    end

    def test_a_name_with_a_colon_in_alias_and_undef_keeps_its_colon
      expected = [
        "def f\n  alias :pym_was_here :old\nend",
        "def f\n  alias :new :pym_was_here\nend",
        "def f\n  undef :pym_was_here\nend",
]

      assert_equal(expected, changed("def f\n  alias :new :old\nend") + changed("def f\n  undef :new\nend"))
    end

    def test_a_block_argument
      assert_equal(["items.each(&:pym_was_here)"], changed("items.each(&:save)"))
    end

    def test_a_symbol_inside_an_interpolation
      assert_equal(["\"\#{:pym_was_here}\""], changed("\"\#{:open}\""))
    end

    def test_the_edit_covers_the_whole_symbol
      edit = edits("ok = :paid\n").first

      assert_equal([5, 10, ":pym_was_here"], [edit.start_offset, edit.end_offset, edit.replacement])
    end
  end
end
