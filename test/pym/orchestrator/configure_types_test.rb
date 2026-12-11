# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that Configure refuses a value of the wrong type for its option, with
  # a message that names the option, the type, the value, and where the value
  # came from, and accepts the values at the edges of each type. A list takes
  # any number of text values, so no value that a KDL file can write is a list
  # of the wrong type for its option, but a number is a text value of the
  # wrong type.
  class ConfigureTypesTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    NUMBER_OR_PERCENT = 'a whole number of 1 or more, or a percentage of the processors such as "50%"'
    LEVELS = '"trace", "debug", "info", "warn", "error", "fatal", or "off"'
    WRONG_VALUES = [
      ["testRunner", 5, "a string"],
      ["concurrency", 0, NUMBER_OR_PERCENT],
      ["concurrency", 2.5, NUMBER_OR_PERCENT],
      ["concurrency", "50", NUMBER_OR_PERCENT],
      ["concurrency", "101%", NUMBER_OR_PERCENT],
      ["concurrency", "5.5%", NUMBER_OR_PERCENT],
      ["concurrency", "50%abc", NUMBER_OR_PERCENT],
      ["concurrency", "abc50%", NUMBER_OR_PERCENT],
      ["concurrency", "50%\n", NUMBER_OR_PERCENT],
      ["zone.red", 101, "a whole number from 0 to 100"],
      ["zone.red", 100.5, "a whole number from 0 to 100"],
      ["zone.yellow", -1, "a whole number from 0 to 100"],
      ["zone.yellow", -0.5, "a whole number from 0 to 100"],
      ["andon", "70", "a number from 0 to 100, or #null"],
      ["andon", 101, "a number from 0 to 100, or #null"],
      ["timeoutMS", -1, "a number of milliseconds, 0 or more"],
      ["timeoutMS", -0.5, "a number of milliseconds, 0 or more"],
      ["timeoutMS", "5000", "a number of milliseconds, 0 or more"],
      ["timeoutFactor", -0.5, "a number of 0 or more"],
      ["timeoutFactor", "2", "a number of 0 or more"],
      ["permit", 7, "language construct names, each a string"],
      ["allowEmpty", "yes", "#true or #false"],
      ["allowEmpty", 1, "#true or #false"],
      ["allowEmpty", nil, "#true or #false"],
      ["incremental", "yes", "#true or #false"],
      ["incremental", nil, "#true or #false"],
      ["force", "yes", "#true or #false"],
      ["force", nil, "#true or #false"],
      ["openReport", nil, "#true or #false"],
      ["greenRabbitTestOnly", "yes", "#true or #false"],
    ].freeze
    # A value outside an option's choices, the choices, and the end of the
    # refusal: the nearest choice, where pym finds one.
    OUTSIDE_CHOICES = [
      ["logLevel", "warning", LEVELS, ' Did you mean "warn"?'],
      ["logLevel", "xyzzy", LEVELS, ""],
      ["logLevel", 3, LEVELS, ""],
      ["logLevel", nil, LEVELS, ""],
      ["dashboard.reportType", "ful", '"full" or "mutationScore"', ' Did you mean "full"?'],
    ].freeze
    RIGHT_VALUES = {
      :concurrency => [1, 16, "0%", "1%", "50%", "100%"],
      :"zone.yellow" => [0, 40, 20.0],
      :"zone.red" => [20, 100, 41.0],
      :andon => [nil, 0, 100, 80.5],
      :timeoutMS => [0, 5000, 0.5, 2500.5],
      :timeoutFactor => [0, 1, 1.5],
      :scope => [[], ["lib/a.rb"]],
      :allowEmpty => [true, false],
      :incremental => [true, false],
      :force => [true, false],
      :openReport => [true, false],
      :greenRabbitTestOnly => [true, false],
      :logLevel => %w[off fatal error warn info debug trace],
    }.freeze
    private_constant(:NUMBER_OR_PERCENT, :LEVELS, :WRONG_VALUES, :OUTSIDE_CHOICES, :RIGHT_VALUES)

    WRONG_VALUES.each_with_index do |(name, value, takes), index|
      define_method(
        :"test_a_value_of_the_wrong_type_for_#{name.tr('.', '_')}_names_the_option_the_type_and_the_value_#{index}"
      ) do
        message = refusal(kdl_options(nest(name, value)))

        assert_equal(
          %("#{kdl_name(name)}" in .config/pym/config.kdl takes #{takes}, but its value is #{kdl_values(value)}.),
          message
        )
      end
    end

    OUTSIDE_CHOICES.each_with_index do |(name, value, choices, nearest), index|
      define_method(:"test_a_value_outside_the_choices_of_#{name.tr('.', '_')}_lists_them_as_the_flag_does_#{index}") do
        message = refusal(kdl_options(nest(name, value)))

        assert_equal(
          %("#{kdl_name(name)}" in .config/pym/config.kdl is #{kdl_values(value)}, ) +
            %(but pym takes only #{choices} for it.#{nearest}),
          message
        )
      end
    end

    RIGHT_VALUES.each do |name, values|
      define_method(:"test_the_edge_values_of_#{name.to_s.tr('.', '_')}_are_accepted") do
        values.each { |value| assert_instance_of(Orchestrator::Configure::Config, configure({}, options: { name => value })) }
      end
    end

    def test_a_value_of_the_wrong_type_on_the_command_line_names_the_flag
      message = refusal({}, options: { :timeoutMS => "fast" })

      assert_equal(
        '"--timeout-ms" on the command line takes a number of milliseconds, 0 or more, ' \
          'but its value is "fast".',
        message
      )
    end

    def test_the_flag_of_a_nested_option_keeps_its_dot_and_dashes_its_words
      message = refusal({}, options: { "dashboard.reportType": "x" })

      assert_match(/\A"--dashboard.report-type" on the command line is /, message)
    end

    private def nest(name, value)
      name.split(".").reverse.reduce(value) { |acc, elem| { elem => acc } }
    end
  end
end
