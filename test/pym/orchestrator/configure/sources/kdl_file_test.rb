# frozen_string_literal: true

require_relative("../../../../support/kdl_files")
require_relative("../../../../support/testing/config_source_contract")
require_relative("../../../../test_helper")

module PokaYokeMutation
  # Checks the adapter for KDL files against the contract of the port, and
  # what a KDL file adds: names in kebab-case, groups as nodes with children,
  # a list as a node's arguments, and KDL 2's values.
  class KdlFileTest < Minitest::Test
    parallelize_me!

    include Testing::ConfigSourceContract
    include KdlFiles

    def source_under_test(path)
      Orchestrator::Configure::Sources::KdlFile.new(path)
    end

    def format_text(options)
      kdl_text(options)
    end

    def malformed_text
      "scope \"lib\n"
    end

    def test_reads_a_name_in_kebab_case_as_the_option_it_spells
      assert_equal([entry(["testRunner"], "minitest")], read_kdl(%(test-runner "minitest"\n)))
    end

    def test_reads_the_options_of_a_group_as_its_children
      assert_equal(
        [entry(%w[zone yellow], 10), entry(%w[zone red], 30)],
        read_kdl("zone {\n  yellow 10\n  red 30\n}\n")
      )
    end

    def test_reads_a_dotted_name_as_one_key
      assert_equal(
        [entry(["minitest.testFiles"], ["test/**/*_test.rb"])],
        read_kdl(%(minitest.test-files "test/**/*_test.rb"\n))
      )
    end

    def test_reads_the_arguments_of_an_option_that_takes_a_list_as_a_list_however_many_there_are
      assert_equal(
        [entry(["scope"], []), entry(["permit"], ["StringLiteral"]), entry(["reporters"], %w[html json])],
        read_kdl(%(scope\npermit "StringLiteral"\nreporters "html" "json"\n))
      )
    end

    def test_reads_kdl_2_values_as_ruby_values
      text = "allow-empty #true\nforce #false\nandon #null\ntimeout-ms 0x1F\ntimeout-factor 1.5e2\nconcurrency 1_000\n"

      assert_equal([true, false, nil, 31, 150.0, 1000], read_kdl(text).map(&:value))
    end

    def test_reads_a_bare_word_as_a_string
      assert_equal([entry(["logLevel"], "debug")], read_kdl("log-level debug\n"))
    end

    def test_reads_a_pattern_in_quotes_or_in_a_raw_string_and_a_bare_word_of_another_option
      assert_equal(
        [entry(["scope"], ["lib/**/*.rb", "app/**/*.rb"]), entry(["reporters"], ["html"])],
        read_kdl(%(scope "lib/**/*.rb" #"app/**/*.rb"#\nreporters html\n))
      )
    end

    def test_reads_a_name_that_is_no_option_as_it_is_written
      assert_equal(
        [entry(["andn"], 5), entry(%w[zon yellow], 1)],
        read_kdl("andn 5\nzon {\n  yellow 1\n}\n")
      )
    end

    def test_reads_the_values_of_a_name_that_is_no_option_as_a_list_unless_it_has_one
      assert_equal([entry(["colour"], %w[red green]), entry(["shade"], [])], read_kdl("colour red green\nshade\n"))
    end

    def test_reads_an_empty_group_and_an_empty_file_as_no_options
      assert_empty(read_kdl("zone {}\n"))
      assert_empty(read_kdl(""))
    end

    def test_reads_a_file_that_starts_with_a_byte_order_mark_and_ends_its_lines_with_crlf
      assert_equal([entry(["andon"], 50)], read_kdl("\uFEFFandon 50\r\n"))
    end

    def test_the_origin_of_its_settings_spells_names_in_kebab_case
      in_file("") do |path|
        origin = Orchestrator::Configure::Sources::KdlFile.new(path, label: ".config/pym/config.kdl").origin

        assert_equal('"test-runner" in .config/pym/config.kdl', origin.mention("testRunner"))
      end
    end
  end
end
