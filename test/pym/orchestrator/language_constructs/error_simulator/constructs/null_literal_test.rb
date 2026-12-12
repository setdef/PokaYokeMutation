# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/null_literal"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class NullLiteralTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::NullLiteral
    end

    def test_is_named_for_the_report
      assert_equal("NullLiteral", construct_errors.name)
    end

    def test_nil_becomes_text
      assert_equal(['"pym was here!"'], replacements("nil"))
    end

    def test_the_edit_covers_the_whole_literal
      edit = edits("ok = nil\n").first

      assert_equal([5, 8, '"pym was here!"'], [edit.start_offset, edit.end_offset, edit.replacement])
    end

    def test_the_red_rabbit_is_the_whole_file_with_nil_replaced
      assert_equal(["ok = \"pym was here!\"\n"], changed("ok = nil\n"))
    end

    def test_makes_a_red_rabbit_of_each_nil_in_the_order_of_the_tree
      assert_equal(2, replacements("def f(a = nil) = [a, nil]").size)
    end

    def test_nil_as_a_receiver_becomes_text
      assert_equal(["\"pym was here!\".to_a\n"], changed("nil.to_a\n"))
    end

    def test_nil_in_a_pattern_becomes_text
      assert_equal(["x in \"pym was here!\"\n"], changed("x in nil\n"))
    end

    def test_makes_no_red_rabbit_of_a_node_that_is_not_the_nil_literal
      assert_empty(edits("a = false\n\"nil\"\n:nil\nb.nil?\nnil_value\n__LINE__\n"))
    end
  end
end
