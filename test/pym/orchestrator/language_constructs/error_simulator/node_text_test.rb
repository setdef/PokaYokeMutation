# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/node_text"

module PokaYokeMutation
  class NodeTextTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def call(source)
      Prism.parse(source).value.statements.body.first
    end

    def test_gives_the_source_of_the_node_when_nothing_changes
      assert_equal("a + b", ErrorSimulator::NodeText.replacing(call("a + b"), []))
    end

    def test_replaces_a_part_of_the_node
      plus = call("a + b")

      assert_equal("a - b", ErrorSimulator::NodeText.replacing(plus, [[plus.message_loc, "-"]]))
    end

    def test_counts_the_offsets_from_the_start_of_the_node_and_not_of_the_file
      plus = Prism.parse("x = 1\ny = a + b").value.statements.body.last.value

      assert_equal("a - b", ErrorSimulator::NodeText.replacing(plus, [[plus.message_loc, "-"]]))
    end

    def test_replaces_several_parts_in_the_order_of_the_source
      plus = call("a + b")
      changes = [[plus.receiver.location, "bb"], [plus.arguments.arguments.first.location, "aaa"]]

      assert_equal("bb + aaa", ErrorSimulator::NodeText.replacing(plus, changes))
    end

    def test_counts_bytes_after_a_multibyte_character
      plus = call("réponse + b")

      assert_equal("réponse - b", ErrorSimulator::NodeText.replacing(plus, [[plus.message_loc, "-"]]))
    end

    def test_gives_back_the_encoding_of_the_source
      plus = call("réponse + b")

      assert_equal(Encoding::UTF_8, ErrorSimulator::NodeText.replacing(plus, [[plus.message_loc, "-"]]).encoding)
    end

    def test_the_change_that_puts_a_node_in_parentheses_covers_the_node
      plus = call("a + b")
      location, text = ErrorSimulator::NodeText.parenthesized(plus)

      assert_equal([plus.location, "(a + b)"], [location, text])
    end
  end
end
