# frozen_string_literal: true

require_relative("../../../../support/kdl_files")
require_relative("../../../../test_helper")

module PokaYokeMutation
  # Checks the shapes of a node that the adapter for KDL files refuses, each
  # with a line that names the node, and the text it can't read.
  class KdlFileRefusalsTest < Minitest::Test
    parallelize_me!

    include KdlFiles

    def test_refuses_a_name_in_camel_case_and_names_the_option_it_means
      assert_equal(
        'Unknown option "testRunner" in config.kdl. Did you mean "test-runner"?',
        kdl_refusal(%(testRunner "rspec"\n))
      )
    end

    def test_refuses_a_name_in_snake_case_or_with_capitals_inside_a_group
      assert_equal(
        [
          'Unknown option "timeout_ms" in config.kdl. Did you mean "timeout-ms"?',
          'Unknown option "dashboard.reportType" in config.kdl. Did you mean "dashboard.report-type"?',
        ].join("\n"),
        kdl_refusal(%(timeout_ms 10\ndashboard {\n  reportType "full"\n}\n))
      )
    end

    def test_refuses_a_name_that_is_no_option_and_not_in_kebab_case_naming_nothing_when_nothing_is_near
      assert_equal('Unknown option "Colour" in config.kdl.', kdl_refusal("Colour #true\n"))
    end

    def test_refuses_a_property
      assert_equal(
        '"andon" in config.kdl has the property limit. Write each value of an option without a name.',
        kdl_refusal("andon limit=50\nandon 50\n").lines.first.chomp
      )
    end

    def test_refuses_a_type_annotation_on_a_node_and_on_a_value
      assert_equal(
        [
          '"andon" in config.kdl has the type annotation (percent). Remove it.',
          '"timeout-ms" in config.kdl has the type annotation (u32). Remove it.',
        ].join("\n"),
        kdl_refusal("(percent)andon 50\ntimeout-ms (u32)100\n")
      )
    end

    def test_refuses_an_option_that_takes_one_value_with_none_or_with_two
      assert_equal(
        [
          '"andon" in config.kdl takes one value, but it has none.',
          '"zone.red" in config.kdl takes one value, but it has 2.',
        ].join("\n"),
        kdl_refusal("andon\nzone {\n  red 30 40\n}\n")
      )
    end

    def test_refuses_children_under_an_option
      assert_equal(
        %("scope" in config.kdl takes values, so it can't have children. Write its values after its name.),
        kdl_refusal(%(scope {\n  lib\n}\n))
      )
    end

    def test_refuses_a_value_for_a_group
      assert_equal(
        %("zone" in config.kdl groups options, so it can't take a value. Write its options inside its braces.),
        kdl_refusal("zone 20 {\n  red 40\n}\n")
      )
    end

    def test_refuses_a_pattern_outside_quotes_which_kdl_can_read_as_a_comment
      assert_equal(
        %("scope" in config.kdl has patterns without quotes: lib, *.rb. Write each pattern in quotes, as ) +
          %("lib/**/*.rb": outside quotes, KDL reads /* as the start of a comment.),
        kdl_refusal("scope lib/**/*.rb\n")
      )
    end

    def test_refuses_one_pattern_outside_quotes_in_a_group
      assert_equal(
        %("minitest.test-files" in config.kdl has a pattern without quotes: test. Write each pattern in quotes, as ) +
          %("lib/**/*.rb": outside quotes, KDL reads /* as the start of a comment.),
        kdl_refusal("minitest {\n  test-files test\n}\n")
      )
    end

    def test_refuses_kdl_1_syntax_and_says_where_and_how_kdl_2_writes_it
      assert_equal(
        "config.kdl isn't valid KDL at line 2, column 13: Expected identifier string. Write it #true, as KDL 2 does.",
        kdl_refusal("andon 50\nallow-empty true\n")
      )
    end

    def test_refuses_kdl_that_does_not_parse_with_the_parsers_help
      assert_equal(
        "config.kdl isn't valid KDL at line 1, column 7: Unexpected newline in single-line quoted string. " \
          "You can make a string multi-line by wrapping it in '\"\"\"', with a newline immediately after the " \
          "opening quotes.",
        kdl_refusal("scope \"lib\n")
      )
    end

    def test_refuses_bytes_that_are_not_valid_utf8_and_says_on_which_line
      assert_equal(
        "config.kdl isn't valid KDL: it holds bytes that aren't valid UTF-8, the first on line 2. " \
          "Save the file as UTF-8.",
        kdl_refusal("andon 50\nscope \"\xFF\"\n")
      )
    end
  end
end
