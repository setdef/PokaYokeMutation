# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

# Checks that Configure reads .config/pym/config.kdl, and that the checks of
# every option name the KDL file's options as the file spells them.
class ConfigureKdlTest < Minitest::Test
  parallelize_me!

  include ConfigProject

  FILE = :".config/pym/config.kdl"
  private_constant(:FILE)

  def test_takes_the_options_of_the_kdl_file
    kdl = %(scope "lib/**/*.rb" "!lib/generated/**"\ntest-runner rspec\nzone {\n  red 30\n}\nandon 25\n)
    config = configure({ FILE => kdl, :"spec/" => nil })

    assert_equal(
      [%w[lib/**/*.rb !lib/generated/**], "rspec", 30, 25],
      [config.scope, config.test_runner, config.zone_red, config.andon]
    )
  end

  def test_takes_the_options_of_the_kdl_file_and_none_of_a_leftover_json_file_beside_it
    config = configure({ FILE => "andon 25\n", :"stryker.config.json" => '{ "andon": 50, "force": true }' })

    assert_equal([25, false], [config.andon, config.force])
  end

  def test_an_unknown_option_suggests_the_nearest_name_in_kebab_case
    assert_equal(
      'Unknown option "timeout-m" in .config/pym/config.kdl. Did you mean "timeout-ms"?',
      refusal({ FILE => "timeout-m 100\n" })
    )
  end

  def test_an_option_given_twice_names_both_ways_it_is_written
    assert_equal(
      '"zone.red" in .config/pym/config.kdl is given twice, as "red" inside "zone" and as "zone.red". Give it once.',
      refusal({ FILE => "zone {\n  red 30\n}\nzone.red 40\n" })
    )
  end

  def test_a_value_of_the_wrong_type_is_written_as_kdl_writes_it
    assert_equal(
      [
        '"allow-empty" in .config/pym/config.kdl takes #true or #false, but its value is "yes".',
        '"andon" in .config/pym/config.kdl takes a number from 0 to 100, or #null, but its value is #true.',
        '"timeout-factor" in .config/pym/config.kdl takes a number of 0 or more, but its value is #-inf.',
        '"timeout-ms" in .config/pym/config.kdl takes a number of milliseconds, 0 or more, but its value is #null.',
      ].join("\n"),
      refusal({ FILE => %(allow-empty "yes"\nandon #true\ntimeout-factor #-inf\ntimeout-ms #null\n) })
    )
  end

  def test_a_named_kdl_file_is_read
    assert_equal(25, configure({ "pym.kdl": "andon 25\n" }, file: "pym.kdl").andon)
  end
end
