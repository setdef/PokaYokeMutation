# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that a refusal of an option that takes null writes null as the
  # value's origin does: `#null` in a file, and `none` on the command line.
  class ConfigureNullTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    def test_a_file_says_null
      message = refusal(kdl_options({ andon: 101 }))

      assert_equal(
        '"andon" in .config/pym/config.kdl takes a number from 0 to 100, or #null, but its value is 101.', message
      )
    end

    def test_a_flag_says_none
      message = refusal({}, options: { andon: 101 })

      assert_equal(
        '"--andon" on the command line takes a number from 0 to 100, or none, but its value is 101.', message
      )
    end
  end
end
