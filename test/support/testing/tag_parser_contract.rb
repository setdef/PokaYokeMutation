# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter/template/tags"

module PokaYokeMutation
  module Testing
    # The tests that every adapter of the
    # `PokaYokeMutation::Orchestrator::Instrumentation::_TagParser` port
    # passes. A test class includes it and defines `parser_under_test`.
    #
    # The contract holds that the parser gives the byte range of each code
    # tag's Ruby and of each comment tag's comment, from its `#`, in the
    # order of the text, leaves out a literal `<%%`, and gives a fault, with
    # the line it is on, for a tag it can't read and for a NUL byte.
    module TagParserContract
      Tags = Orchestrator::LanguageConstructs::Instrumenter::Template::Tags
      private_constant(:Tags)

      def test_it_gives_each_code_tags_ruby_with_each_kind_of_opening_and_closing
        assert_tags(
          Tags.new(code: [6...13, 23...29, 36...39, 46...51], comments: []),
          "<p><%= a + b -%></p>\n<% if x %>\n<%== y =%>\n<%- end %>\n"
        )
      end

      def test_it_gives_a_comment_tags_comment_from_its_hash
        assert_tags(Tags.new(code: [25...28], comments: [2...19]), "<%# pym permit all %>\n<%= a %>")
      end

      def test_it_leaves_out_a_literal_tag
        assert_tags(Tags.new(code: [12...15], comments: []), "<%% a %>\n<%= b %>")
      end

      def test_its_ranges_count_bytes
        assert_tags(Tags.new(code: [6...9], comments: []), "é <%= a %>")
      end

      def test_a_tag_it_cannot_read_gives_a_fault_at_its_line
        reason = "Herb can't read the template's tags: ERB tag `<%` at (2:0) is missing closing `%>`"

        assert_tags(Tags.unread(reason, 2), "<p>\n<% a ")
      end

      # Herb stops reading at a NUL byte without an error.
      def test_a_nul_byte_gives_a_fault_at_its_line
        reason = "the template holds a NUL byte, after which Herb reads no tags"

        assert_tags(Tags.unread(reason, 2), "<% a %>\n\0<% b %>")
      end

      private def assert_tags(expected, text)
        assert_equal(expected, parser_under_test.call(text))
      end
    end
  end
end
