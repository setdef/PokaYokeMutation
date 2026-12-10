# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

# Checks that the options that take a number accept a fraction as well as a
# whole number, as StrykerJS's schema does, except zone.yellow and zone.red,
# which take whole numbers only because the report schema types the thresholds
# they convert to as integers, and refuse a number that is not finite.
class ConfigureNumbersTest < Minitest::Test
  parallelize_me!

  include ConfigProject

  def test_a_fraction_in_a_file_is_kept_as_it_is
    kdl = "zone {\n  yellow 10\n  red 30\n}\nandon 80.5\ntimeout-ms 2500.5\n"
    config = configure(kdl_config(kdl))

    assert_equal([10, 30, 80.5, 2500.5], [config.zone_yellow, config.zone_red, config.andon, config.timeout_ms])
  end

  def test_a_whole_number_stays_a_whole_number
    config = configure({}, options: { :andon => 80, :timeoutMS => 2500 })

    assert_equal([Integer, Integer], [config.andon.class, config.timeout_ms.class])
  end

  def test_a_number_that_is_not_finite_is_refused_for_every_option_that_takes_a_number
    names = %i[timeoutMS timeoutFactor greenRabbitTestTimeoutMinutes zone.yellow zone.red andon]
    refused = names.to_h do |name|
      [name, [Float::INFINITY, Float::NAN].map { |value| refusal({}, options: { name => value }).lines.count }]
    end

    assert_equal(names.to_h { |name| [name, [1, 1]] }, refused)
  end

  def test_a_factor_that_is_not_finite_is_refused_naming_the_value
    messages = [Float::INFINITY, Float::NAN].map { |value| refusal({}, options: { :timeoutFactor => value }) }

    assert_equal(
      [
        '"--timeout-factor" on the command line takes a number of 0 or more, but its value is Infinity.',
        '"--timeout-factor" on the command line takes a number of 0 or more, but its value is NaN.',
      ],
      messages
    )
  end

  def test_a_whole_number_too_big_for_a_float_is_refused_as_infinite
    message = refusal({}, options: { :timeoutFactor => 10 ** 400 })

    assert_includes(message, '"--timeout-factor" on the command line takes a number of 0 or more, but its value is 10')
  end

  def test_a_whole_timeout_too_big_for_a_float_is_refused_as_infinite
    message = refusal({}, options: { :timeoutMS => 10 ** 400 })

    assert_includes(message, '"--timeout-ms" on the command line takes a number of milliseconds, 0 or more')
  end

  def test_the_green_rabbit_test_takes_a_fraction_of_a_minute
    config = configure(kdl_config("green-rabbit-test-timeout-minutes 0.5\n"))

    assert_in_delta(0.5, config.green_rabbit_test_timeout_minutes)
  end

  def test_a_negative_green_rabbit_test_limit_is_refused
    assert_equal(
      '"--green-rabbit-test-timeout-minutes" on the command line takes a number of minutes, 0 or more, ' \
        "but its value is -1.",
      refusal({}, options: { :greenRabbitTestTimeoutMinutes => -1 }).lines.last.strip
    )
  end
end
