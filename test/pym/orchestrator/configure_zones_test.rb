# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

# Checks that Configure refuses a yellow zone that starts above the red one,
# and says where each of the two values came from.
class ConfigureZonesTest < Minitest::Test
  parallelize_me!

  include ConfigProject

  def test_a_file_with_yellow_above_red_is_refused_naming_both_options
    message = refusal(kdl_config("zone {\n  yellow 50\n  red 30\n}\n"))

    assert_equal(
      %("zone.yellow" in .config/pym/config.kdl is 50, which is above "zone.red" in .config/pym/config.kdl (30). ) +
        %("zone.yellow" can't be above "zone.red".),
      message
    )
  end

  def test_a_yellow_above_the_default_red_is_refused_naming_the_default
    message = refusal(kdl_config("zone {\n  yellow 50\n}\n"))

    assert_equal(
      %("zone.yellow" in .config/pym/config.kdl is 50, which is above "zone.red" by default (40). ) +
        %("zone.yellow" can't be above "zone.red".),
      message
    )
  end

  def test_a_red_below_the_default_yellow_is_refused_naming_the_default
    message = refusal({}, options: { :"zone.red" => 10 })

    assert_equal(
      %("zone.yellow" by default is 20, which is above "--zone.red" on the command line (10). ) +
        %("zone.yellow" can't be above "zone.red".),
      message
    )
  end

  def test_the_flag_that_replaces_the_files_yellow_is_the_one_checked
    files = kdl_config("zone {\n  yellow 50\n}\n")

    assert_equal(5, configure(files, options: { :"zone.yellow" => 5 }).zone_yellow)
  end

  def test_the_flag_that_replaces_the_files_red_is_the_one_checked
    files = kdl_config("zone {\n  red 10\n}\n")

    assert_equal(90, configure(files, options: { :"zone.red" => 90 }).zone_red)
  end

  def test_equal_zones_are_accepted
    config = configure({}, options: { :"zone.yellow" => 30, :"zone.red" => 30 })

    assert_equal([30, 30], [config.zone_yellow, config.zone_red])
  end

  def test_a_value_out_of_range_is_the_only_problem_reported
    message = refusal({}, options: { :"zone.red" => 150 })

    assert_equal(
      '"--zone.red" on the command line takes a whole number from 0 to 100, but its value is 150.',
      message
    )
  end

  # The report schema gives the thresholds that the zones convert to the type integer.
  def test_a_fractional_yellow_in_a_file_is_refused_as_not_a_whole_number
    message = refusal(kdl_config("zone {\n  yellow 20.5\n}\n"))

    assert_equal(
      '"zone.yellow" in .config/pym/config.kdl takes a whole number from 0 to 100, but its value is 20.5.',
      message
    )
  end

  def test_a_fractional_red_on_the_command_line_is_refused_as_not_a_whole_number
    message = refusal({}, options: { :"zone.red" => 30.5 })

    assert_equal(
      '"--zone.red" on the command line takes a whole number from 0 to 100, but its value is 30.5.',
      message
    )
  end

  def test_a_number_with_a_zero_fraction_is_a_whole_number
    config = configure({}, options: { :"zone.yellow" => 10.0, :"zone.red" => 30.0 })

    assert_equal([10.0, 30.0], [config.zone_yellow, config.zone_red])
  end

  def test_a_number_with_a_zero_fraction_is_held_as_an_integer
    config = configure({}, options: { :"zone.yellow" => 10.0, :"zone.red" => 30.0 })

    assert_equal([Integer, Integer], [config.zone_yellow.class, config.zone_red.class])
  end

  def test_andon_still_takes_a_fraction
    assert_in_delta(19.5, configure({}, options: { andon: 19.5 }).andon, 0.001)
  end

  def test_a_value_of_the_wrong_type_is_the_only_problem_reported
    message = refusal({}, options: { :"zone.yellow" => "lots", :"zone.red" => 30 })

    assert_equal(
      '"--zone.yellow" on the command line takes a whole number from 0 to 100, but its value is "lots".',
      message
    )
  end
end
