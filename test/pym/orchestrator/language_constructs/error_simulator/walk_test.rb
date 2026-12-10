# frozen_string_literal: true

require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require_relative("../../../../support/fake_construct_errors")

module PokaYokeMutation
  class WalkTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def integers(name, to)
      FakeConstructErrors.new(name) do |node, _ancestors|
        node.is_a?(Prism::IntegerNode) ? [ErrorSimulator::Edit.over(node.location, to)] : []
      end
    end

    def walk(source, *simulated_errors, **)
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      ErrorSimulator::Walk.new(parsed, simulated_errors:, policy: SilentPolicy.of, **).red_rabbits
    end

    def summary(red_rabbits)
      red_rabbits.map { |each| [each.id, each.construct_name, each.start_offset, each.replacement] }
    end

    def test_makes_a_red_rabbit_of_each_edit_with_the_file_and_the_name_of_its_language_construct
      expected = SharedKernel::Verification::RedRabbit.new(
        id: 1, file: "lib/a.rb", construct_name: "Nines", start_offset: 4, end_offset: 5, replacement: "9"
      )

      assert_equal([expected], walk("x = 1\n", integers("Nines", "9")))
    end

    def test_gives_a_red_rabbit_the_description_of_its_edit
      described = FakeConstructErrors.new("Described") do |node, _ancestors|
        node.is_a?(Prism::IntegerNode) ? [ErrorSimulator::Edit.over(node.location, "9", "One became nine.")] : []
      end

      assert_equal(["One became nine."], walk("x = 1\n", described).map(&:description))
    end

    def test_makes_no_red_rabbit_where_no_errors_have_an_edit
      assert_empty(walk("x = a\n", integers("Nines", "9")))
    end

    def test_has_no_red_rabbit_with_no_errors
      assert_empty(walk("x = 1\n"))
    end

    def test_counts_the_ids_up_from_the_first_id
      assert_equal([8, 9], walk("x = [1, 2]\n", integers("Nines", "9"), first_id: 8).map(&:id))
    end

    def test_puts_the_red_rabbits_of_each_language_construct_together_in_the_order_of_the_list
      red_rabbits = walk("x = [1, 2]\n", integers("Nines", "9"), integers("Zeros", "0"))
      expected = [[1, "Nines", 5, "9"], [2, "Nines", 8, "9"], [3, "Zeros", 5, "0"], [4, "Zeros", 8, "0"]]

      assert_equal(expected, summary(red_rabbits))
    end

    def test_puts_a_language_constructs_red_rabbits_in_the_order_its_sites_start
      # The tree lists an if's condition before its body, though the body starts first.
      red_rabbits = walk("x = [1, 2] if 3\n", integers("Nines", "9"))

      assert_equal([5, 8, 14], red_rabbits.map(&:start_offset))
    end

    def test_puts_the_edits_of_one_site_in_the_order_the_language_construct_gives_them
      both = FakeConstructErrors.new("Both") do |node, _ancestors|
        node.is_a?(Prism::IntegerNode) ? %w[9 8].map { |to| ErrorSimulator::Edit.over(node.location, to) } : []
      end

      assert_equal(%w[9 8], walk("x = 1\n", both).map(&:replacement))
    end

    def test_puts_the_outer_site_first_where_two_sites_start_together
      both = FakeConstructErrors.new("Both") do |node, _ancestors|
        if [Prism::ArrayNode, Prism::IntegerNode].include?(node.class)

          [ErrorSimulator::Edit.over(node.location, "9")]
        else
          []
        end
      end

      assert_equal([[1, "Both", 4, "9"], [2, "Both", 5, "9"]], summary(walk("x = [1]\n", both)))
    end

    def test_orders_by_the_start_of_the_site_and_not_of_the_edit
      # The edit of the unless covers only its keyword, which starts after the
      # 1 inside it, though the unless starts first.
      mixed = FakeConstructErrors.new("Mixed") do |node, _ancestors|
        case node
        when Prism::UnlessNode then [ErrorSimulator::Edit.over(node.keyword_loc, "if")]
        when Prism::IntegerNode then [ErrorSimulator::Edit.over(node.location, "9")]
        else []
        end
      end

      assert_equal([[1, "Mixed", 5, "if"], [2, "Mixed", 2, "9"]], summary(walk("p(1) unless c\n", mixed)))
    end

    def test_gives_each_language_construct_the_ancestors_of_the_node
      seen = []
      recorder = FakeConstructErrors.new("Recorder") do |node, ancestors|
        seen << ancestors.map(&:class) if node.is_a?(Prism::IntegerNode)
        []
      end
      walk("[1]\n", recorder)

      assert_equal([[Prism::ProgramNode, Prism::StatementsNode, Prism::ArrayNode]], seen)
    end

    def test_leaves_out_the_sites_of_a_traversal
      assert_empty(walk("require 'json'\nsig { 1 }\n", integers("Nines", "9")))
    end

    def test_leaves_out_a_red_rabbit_that_gives_the_original_file
      assert_empty(walk("x = 1\n", integers("Ones", "1")))
    end

    def test_leaves_out_the_red_rabbit_of_a_later_language_construct_that_gives_the_same_file
      assert_equal([[1, "First", 4, "9"]], summary(walk("x = 1\n", integers("First", "9"), integers("Second", "9"))))
    end

    def test_numbers_the_red_rabbits_of_the_default_language_constructs_in_the_order_of_all
      result = Prism.parse("!c\nx = a + b\n")
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", result)
      red_rabbits = ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of).red_rabbits

      assert_equal(%w[ArithmeticOperator BooleanLiteral], red_rabbits.map(&:construct_name))
      assert_equal([1, 2], red_rabbits.map(&:id))
    end

    def test_refuses_a_file_that_does_not_parse
      error = assert_raises(ArgumentError) { walk("x = (\n") }

      assert_equal("pym can't parse lib/a.rb, so it can't simulate errors in it", error.message)
    end
  end
end
