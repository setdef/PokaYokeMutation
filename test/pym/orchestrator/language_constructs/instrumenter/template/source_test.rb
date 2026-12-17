# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/instrumenter/template/source"

module PokaYokeMutation
  # The Ruby of a template, from the template's text and the byte range of the
  # Ruby in each code tag, written here by hand as a parser of templates would
  # give them.
  class TemplateSourceTest < Minitest::Test
    parallelize_me!

    Source = Orchestrator::LanguageConstructs::Instrumenter::Template::Source
    Stretch = Data.define(:start_offset, :end_offset)
    private_constant(:Source, :Stretch)

    def test_the_ruby_keeps_each_tags_ruby_at_its_place_and_ends_it_with_a_semicolon
      source = Source.new(text: "<p><%= a + b %></p>\n", tags: [6...13])

      assert_equal("       a + b ;     \n", source.ruby)
    end

    def test_the_ruby_has_the_templates_size_and_its_line_breaks
      text = "<% if paid %>\r\n  <p>Paid</p>\r\n<% end %>\r\n"
      ruby = Source.new(text:, tags: [2...11, 32...37]).ruby

      assert_equal(["   if paid ; \r\n             \r\n   end ; \r\n", text.bytesize], [ruby, ruby.bytesize])
    end

    # The euro sign takes 3 bytes, and e with an acute accent 2.
    def test_a_character_of_several_bytes_outside_a_tag_becomes_a_space_for_each_byte_and_one_inside_stays
      text = "€ <%= \"é\" %>\n"
      ruby = Source.new(text:, tags: [7...13]).ruby

      assert_equal(["        \"é\" ; \n", Encoding::UTF_8], [ruby, ruby.encoding])
    end

    def test_a_tag_over_several_lines_keeps_its_lines
      text = "<%\n  total = a +\n    b\n%>\n"

      assert_equal("  \n  total = a +\n    b\n; \n", Source.new(text:, tags: [2...23]).ruby)
    end

    def test_the_ruby_of_tags_that_span_one_another_parses_as_one_script
      text = "<% items.each do |item| %>\n  <li><%= item %></li>\n<% end %>\n"
      ruby = Source.new(text:, tags: [2...24, 36...42, 52...57]).ruby

      assert_predicate(Prism.parse(ruby), :success?)
    end

    def test_a_template_with_no_code_tag_has_ruby_of_spaces_and_line_breaks
      assert_equal("   \n    \n", Source.new(text: "<p>\n</p>\n", tags: []).ruby)
    end

    def test_a_stretch_inside_the_ruby_of_one_tag_is_in_one_tag
      source = Source.new(text: "<% a %><%= b + c %>\n", tags: [2...5, 10...17])

      assert_equal([true, true, true], [[2, 5], [11, 16], [10, 17]].map { |range| in_one_tag?(source, *range) })
    end

    def test_a_stretch_that_leaves_a_tags_ruby_or_spans_two_tags_is_not_in_one_tag
      source = Source.new(text: "<% a %><%= b + c %>\n", tags: [2...5, 10...17])

      assert_equal([false, false, false], [[3, 11], [5, 7], [16, 18]].map { |range| in_one_tag?(source, *range) })
    end

    def test_a_stretch_past_the_last_tag_is_in_no_tag
      refute(in_one_tag?(Source.new(text: "<% a %> b\n", tags: [2...5]), 8, 9))
    end

    def in_one_tag?(source, start_offset, end_offset)
      source.in_one_tag?(Stretch.new(start_offset:, end_offset:))
    end

    def refusal(tags, text = "<% a %><% b %>\n")
      error = assert_raises(ArgumentError) { Source.new(text:, tags:) }
      error.message
    end

    def test_a_range_that_includes_its_end_gives_the_same_bytes_as_one_that_excludes_it
      text = "<% a %><% b %>\n"

      assert_equal(Source.new(text:, tags: [2...5, 9...12]).ruby, Source.new(text:, tags: [2..4, 9..11]).ruby)
    end

    # The closing of the first tag is its % and the > after it, so the next
    # range may start on that >, the first byte that its semicolon leaves free.
    def test_a_range_may_start_on_the_byte_after_the_semicolon_of_the_range_before_it
      assert_equal("  a;b; \n", Source.new(text: "<%a%b%>\n", tags: [2...3, 4...5]).ruby)
    end

    def test_an_empty_range_is_a_tag_with_no_ruby
      assert_equal("   ; \n", Source.new(text: "<%=%>\n", tags: [3...3]).ruby)
    end

    def test_it_refuses_ranges_out_of_order_or_where_one_ends_in_the_next
      refusals = [refusal([9...12, 2...5]), refusal([2...5, 5...7])]

      messages = %w[2...5 5...7].map do |range|
        "The Ruby of a tag at bytes #{range} starts before the end of the tag before it."
      end

      assert_equal(messages, refusals)
    end

    def test_it_refuses_a_range_that_leaves_no_byte_for_the_closing_of_its_tag
      assert_equal("The Ruby of a tag at bytes 2...4 ends with the template.", refusal([2...4], "<% a"))
    end

    def test_it_refuses_a_range_that_ends_at_a_line_break
      assert_equal(
        ["The Ruby of a tag at bytes 2...4 is followed by a line break."] * 2,
        [refusal([2...4], "<% a\n%>"), refusal([2...4], "<% a\r\n%>")]
      )
    end

    # The ; that ends a tag's Ruby, and the spaces of its closing, lie on the
    # line of a comment in the tag, so the comment's text stops at the tag's
    # end. A comment tag's comment comes at its line, among the others.
    def test_the_comments_are_each_code_tags_comment_to_its_end_and_each_comment_tags_in_the_order_of_lines
      text = "<% a # one %>\n<%# two %>\n<%= b # three %>\n"
      source = Source.new(text:, tags: [2...11, 28...39], comments: [16...22])
      comments = source.comments(Prism.parse(source.ruby, partial_script: true))

      assert_equal(
        [[" one ", 1], [" two ", 2], [" three ", 3]],
        comments.map do |comment|
          [comment.text, comment.line]
        end
      )
    end
  end
end
