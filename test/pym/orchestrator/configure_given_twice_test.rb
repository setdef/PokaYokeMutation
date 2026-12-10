# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

# Checks that Configure refuses a file that gives one option in both of its
# spellings, a nested one and a dotted one, and names both keys.
class ConfigureGivenTwiceTest < Minitest::Test
  parallelize_me!

  include ConfigProject

  def test_a_nested_key_and_a_dotted_key_for_one_option_are_refused_naming_both
    kdl = "zone {\n  red 50\n}\nzone.red 70\n"

    assert_equal(
      '"zone.red" in .config/pym/config.kdl is given twice, as "red" inside "zone" ' \
        'and as "zone.red". Give it once.',
      refusal(kdl_config(kdl))
    )
  end

  def test_the_keys_are_named_in_the_order_the_file_gives_them
    kdl = "zone.red 70\nzone {\n  red 50\n}\n"

    assert_equal(
      '"zone.red" in .config/pym/config.kdl is given twice, as "zone.red" ' \
        'and as "red" inside "zone". Give it once.',
      refusal(kdl_config(kdl))
    )
  end

  def test_each_option_given_twice_has_its_line
    kdl = "zone {\n  yellow 5\n  red 50\n}\nzone.yellow 7\nzone.red 70\n"

    assert_equal(2, refusal(kdl_config(kdl)).lines.count)
  end

  def test_the_two_spellings_for_different_options_are_accepted
    config = configure(kdl_config("zone {\n  yellow 10\n}\nzone.red 30\n"))

    assert_equal([10, 30], [config.zone_yellow, config.zone_red])
  end

  def test_a_flag_over_the_file_is_not_an_option_given_twice
    kdl = "zone {\n  yellow 5\n}\n"

    assert_equal(7, configure(kdl_config(kdl), options: { :"zone.yellow" => 7 }).zone_yellow)
  end

  def test_an_option_that_a_flag_gives_in_two_spellings_is_refused_too
    options = { allowEmpty: false }
    options["allowEmpty"] = true
    message = refusal({}, options:)

    assert_equal('"--allow-empty" on the command line is given twice. Give it once.', message)
  end

  def test_an_option_that_a_file_writes_the_same_way_three_times_is_refused_once_with_the_count
    message = refusal({ ".config/pym/config.kdl": "andon 10\nandon 20\nandon 30\n" })

    assert_equal('"andon" in .config/pym/config.kdl is given 3 times. Give it once.', message)
  end
end
