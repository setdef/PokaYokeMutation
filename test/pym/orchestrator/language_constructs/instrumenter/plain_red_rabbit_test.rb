# frozen_string_literal: true

require_relative("../../../../support/running_syntax")
require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  class PlainRedRabbitTest < Minitest::Test
    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:RedRabbit)

    parallelize_me!

    PlainRedRabbit = Orchestrator::LanguageConstructs::Instrumenter::PlainRedRabbit
    Span = Orchestrator::LanguageConstructs::Instrumenter::Span
    private_constant(:PlainRedRabbit, :Span)

    HEREDOC = "x = <<EOS\nhi\nEOS\np 1\n"
    private_constant(:HEREDOC)

    def plain(source, needle, replacement, node, bodies: [])
      start_offset = source.index(needle)
      end_offset = start_offset + needle.bytesize
      red_rabbit = RedRabbit.new(id: 1, file: "a.rb", construct_name: "Case", start_offset:, end_offset:, replacement:)
      spans = bodies.map { |body| Span.new(start_offset: body.begin, end_offset: body.end) }
      PlainRedRabbit.new(red_rabbit:, bodies: spans, node: Span.new(start_offset: node.begin, end_offset: node.end))
    end

    def inside_text(plain, source)
      inside = plain.inside
      plain.text(source).byteslice(inside.start_offset, inside.end_offset - inside.start_offset)
    end

    def test_the_text_has_the_nodes_edited_source_in_parentheses
      source = "total = a + b * c\n"

      assert_equal("total = a + (b - c)\n", plain(source, "b * c", "b - c", 12...17).text(source))
    end

    def test_the_text_leaves_out_the_bodies
      plain = plain(HEREDOC, "<<EOS", "'z'", 4...9, bodies: [10...17])

      assert_equal("x = ('z')\np 1\n", plain.text(HEREDOC))
    end

    def test_the_plain_red_rabbit_parses_when_its_text_does
      source = "total = a + b\n"
      parses = plain(source, "a + b", "a - b", 8...13)
      does_not = plain(source, "a + b", "a +", 8...13)

      syntax = RunningSyntax::SYNTAX

      assert_equal([true, false], [parses.valid?(source, syntax), does_not.valid?(source, syntax)])
    end

    # Under Ruby 3.3, `it` is a call of a method. Under Ruby 3.4 and later it
    # reads the block's parameter.
    def test_the_plain_red_rabbit_parses_with_the_syntax_it_is_given
      source = "[1].each { 1 }\n"
      plain = plain(source, "1 }", "it }", 11...14)
      reads = %w[3.3.7 4.0.2].map do |ruby_version|
        plain.parse(source, SharedKernel::LanguageConstructs::Syntax.new(ruby_version:)).value.inspect
      end

      assert_equal([false, true], reads.map { |tree| tree.include?("ItLocalVariableReadNode") })
    end

    def test_the_red_rabbits_text_lies_inside_the_parentheses
      source = "total = a + b * c\n"

      assert_equal("b - c", inside_text(plain(source, "b * c", "b - c", 12...17), source))
    end

    def test_the_red_rabbits_text_lies_inside_the_parentheses_after_the_bodies_are_left_out
      plain = plain(HEREDOC, "<<EOS", "'zz'", 4...9, bodies: [10...17])

      assert_equal("'zz'", inside_text(plain, HEREDOC))
    end

    def test_a_body_inside_the_node_shortens_the_text_inside_the_parentheses
      source = "[f(<<EOS)\nhi\nEOS\n]\n"
      plain = plain(source, "f", "g", 0...18, bodies: [10...17])

      assert_equal("[g(<<EOS)\n]", inside_text(plain, source))
    end
  end
end
