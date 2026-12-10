# frozen_string_literal: true

require_relative("test_helper")

require_relative("../tasks/language_constructs")

# Checks that docs/reference/language-constructs.md is the page that the error
# simulator and the entries give, and how LanguageConstructs writes an entry
# and refuses one that the error simulator doesn't bear out.
class LanguageConstructsTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  private_constant(:ROOT)

  def test_the_page_is_the_one_that_the_error_simulator_and_the_entries_give
    assert_equal(
      LanguageConstructs.of_pym.to_s,
      File.read(File.join(ROOT, LanguageConstructs::PATH), encoding: Encoding::UTF_8),
      "Run rake docs:language_constructs to write the page again."
    )
  end

  def test_a_row_is_one_red_rabbit_of_the_example
    assert_includes(
      page(entry(examples: ["total = subtotal + shipping"])).lines(chomp: true),
      "| `total = subtotal + shipping` | `total = subtotal - shipping` |"
    )
  end

  def test_a_row_shows_only_the_line_that_the_red_rabbit_changes_without_its_indentation
    example = "def total\n  subtotal - discount\nend"

    assert_includes(
      page(entry(name: "BlockStatement", examples: [example])).lines(chomp: true),
      "| `subtotal - discount` | `nil` |"
    )
  end

  def test_a_row_escapes_a_pipe_for_the_table
    example = "line_items.each { |item| sum += item }"

    assert_includes(
      page(entry(name: "BlockStatement", examples: [example])).lines(chomp: true),
      "| `line_items.each { \\|item\\| sum += item }` | `line_items.each { \\|item\\| nil }` |"
    )
  end

  def test_a_row_with_a_backtick_takes_two_for_its_code
    assert_includes(
      page(entry(examples: ["count = `wc -l`.to_i + 1"])).lines(chomp: true),
      "| `` count = `wc -l`.to_i + 1 `` | `` count = `wc -l`.to_i - 1 `` |"
    )
  end

  def test_an_entry_lists_what_pym_leaves_alone
    left_alone = LanguageConstructs::LeftAlone.new("A string, as in `\"=\" * 40`.", ['"=" * 40'])
    lines = page(entry(left_alone: [left_alone])).lines(chomp: true)

    assert_equal(["What `pym` leaves alone:", "", "- A string, as in `\"=\" * 40`."], lines.last(3))
  end

  def test_an_example_that_gives_the_construct_no_red_rabbit_is_refused
    error = assert_raises(ArgumentError) { page(entry(examples: ["total = subtotal ** 2"])) }

    assert_match(/ArithmeticOperator.*total = subtotal \*\* 2/, error.message)
  end

  def test_an_example_whose_change_spans_several_lines_is_refused
    example = "def total\n  subtotal - discount\n  shipping\nend"

    assert_raises(ArgumentError) { page(entry(name: "BlockStatement", examples: [example])) }
  end

  def test_something_left_alone_that_gives_the_construct_a_red_rabbit_is_refused
    left_alone = LanguageConstructs::LeftAlone.new("Sums.", ["total = subtotal + shipping"])
    error = assert_raises(ArgumentError) { page(entry(left_alone: [left_alone])) }

    assert_match(/ArithmeticOperator.*total = subtotal \+ shipping/, error.message)
  end

  def test_a_language_construct_without_an_entry_is_refused
    error = assert_raises(ArgumentError) do
      LanguageConstructs.new(%w[ArithmeticOperator Regex], [entry]).to_s
    end

    assert_match(/Regex/, error.message)
  end

  def test_an_entry_for_a_name_that_no_language_construct_has_is_refused
    error = assert_raises(ArgumentError) do
      LanguageConstructs.new(%w[ArithmeticOperator], [entry, entry(name: "Arithmetic")]).to_s
    end

    assert_match(/Arithmetic\b/, error.message)
  end

  def test_the_entries_follow_the_order_of_the_names
    names = %w[BlockStatement ArithmeticOperator]
    entries = [entry, entry(name: "BlockStatement", examples: ["def total\n  subtotal\nend"])]
    headings = LanguageConstructs.new(names, entries).to_s.lines(chomp: true).grep(/\A## /)

    assert_equal(["## `BlockStatement`", "## `ArithmeticOperator`"], headings)
  end

  def test_the_examples_of_method_expression_show_every_method_that_pym_swaps_or_removes
    simulator = PokaYokeMutation.const_get(:Orchestrator)::LanguageConstructs::ErrorSimulator
    swapped = simulator.const_get(:MethodSwaps).const_get(:PAIRS).keys
    removed = construct(:MethodExpression).const_get(:REMOVALS)
    shown = LanguageConstructs.entries.find { |each| each.name == "MethodExpression" }
      .examples

    expected = (swapped + removed).map { |name| "value.#{name}" }

    assert_equal(expected.sort, shown.sort)
  end

  private def construct(name)
    PokaYokeMutation.const_get(:Orchestrator)::LanguageConstructs::ErrorSimulator.const_get(:Constructs).const_get(name)
  end

  private def entry(name: "ArithmeticOperator", examples: ["total = subtotal + shipping"], left_alone: [])
    LanguageConstructs::Entry.new(name:, covers: "Covers.", examples:, left_alone:)
  end

  private def page(entry)
    LanguageConstructs.new([entry.name], [entry]).to_s
  end
end
