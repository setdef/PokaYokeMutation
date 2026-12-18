# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that Configure refuses a value of the wrong type that a flag gives,
  # with a message that names the flag as it is typed on the command line.
  class ConfigureFlagTypesTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    def test_a_value_of_the_wrong_type_on_the_command_line_names_the_flag
      message = refusal({}, options: { :timeoutMS => "fast" })

      assert_equal(
        '"--timeout-ms" on the command line takes a number of milliseconds, 0 or more, ' \
          'but its value is "fast".',
        message
      )
    end
  end
end
