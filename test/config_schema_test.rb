# frozen_string_literal: true

require_relative("test_helper")

require_relative("../tasks/config_schema")

# Checks that schemas/pym.config.kdl-schema.kdl is the schema that the options
# of pym give, and how ConfigSchema writes an option, a list, and a group.
class ConfigSchemaTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  private_constant(:ROOT)

  def test_the_schema_file_is_the_one_that_the_options_of_pym_give
    assert_equal(
      ConfigSchema.of_pym.to_s,
      File.read(File.join(ROOT, ConfigSchema::PATH), encoding: Encoding::UTF_8),
      "Run rake config:schema to write the schema again."
    )
  end

  def test_an_option_that_takes_one_value_takes_exactly_one_of_its_types_once
    assert_equal(<<~KDL.lines(chomp: true), nodes(ConfigSchema::Option.new("andon", false, %w[number null], [], nil)))
      node andon {
          max 1
          value {
              min 1
              max 1
              type "number" "null"
          }
      }
    KDL
  end

  def test_a_whole_number_and_a_web_address_are_a_number_and_a_string_of_kdl
    lines = nodes(ConfigSchema::Option.new("concurrency", false, ["whole number", "web address"], [], nil))

    assert_equal([%(        type "number" "string")], lines.grep(/type /))
  end

  def test_an_option_that_takes_some_values_alone_lists_them
    lines = nodes(ConfigSchema::Option.new("log-level", false, %w[string], %w[off warn], nil))

    assert_equal([%(        enum "off" "warn")], lines.grep(/enum/))
  end

  def test_an_option_that_takes_numbers_in_a_range_gives_both_ends
    lines = nodes(ConfigSchema::Option.new("andon", false, %w[number], [], 0..100))

    assert_equal([%(        ">=" 0), %(        "<=" 100)], lines.grep(/[<>]=/))
  end

  def test_an_option_that_takes_numbers_with_no_upper_limit_gives_the_lower_one_alone
    lines = nodes(ConfigSchema::Option.new("timeout-ms", false, %w[number], [], 0..))

    assert_equal([%(        ">=" 0)], lines.grep(/[<>]=/))
  end

  def test_the_choices_and_ranges_are_those_that_the_options_accept
    kinds = PokaYokeMutation.const_get(:Orchestrator)::Configure::Types::KINDS

    assert_equal(
      [%w[trace debug info warn error fatal off], 0..100, 1..],
      [kinds["logLevel"].limits.choices, kinds["andon"].limits.range, kinds["concurrency"].limits.range]
    )
  end

  def test_an_option_that_takes_a_list_takes_any_number_of_values
    assert_equal(
      ["node permit {", "    max 1", "    value {", "        min 0", %(        type "string"), "    }", "}"],
      nodes(ConfigSchema::Option.new("permit", true, %w[string], [], nil))
    )
  end

  def test_the_options_of_a_group_are_the_children_of_a_node_that_takes_no_value
    lines = nodes(ConfigSchema::Option.new("zone.yellow", false, %w[number], [], nil))

    assert_equal(
      ["node zone {", "    value {", "        max 0", "    }", "    children {", "        node yellow {"],
      lines.first(6)
    )
  end

  def test_the_options_of_a_group_share_its_node
    lines = nodes(
      ConfigSchema::Option.new("zone.yellow", false, %w[number], [], nil),
      ConfigSchema::Option.new("zone.red", false, %w[number], [], nil)
    )

    assert_equal(%w[zone yellow red], lines.grep(/node /).map { |line| line.split[1] })
  end

  private def nodes(*options)
    text = ConfigSchema.new(options).to_s
    lines = text.lines(chomp: true).drop_while { |line| line != "document {" }
    lines[4...-1].map { |line| line.delete_prefix("    ") }
  end
end
