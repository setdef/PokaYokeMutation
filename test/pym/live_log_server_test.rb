# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("../test_helper")

# Checks what the report's server process loads, which only the server needs
# and nothing that only the run needs.
class LiveLogServerProgramTest < Minitest::Test
  parallelize_me!

  PROGRAM = File.expand_path("../../lib/pym/live_log_server", __dir__)
  private_constant(:PROGRAM)

  def test_the_server_loads_no_library_that_only_the_run_needs
    script = "puts($LOADED_FEATURES.grep(/securerandom|random\\/formatter/))"
    loaded = IO.popen([*LeanRuby::COMMAND, "-r", PROGRAM, "-e", script], &:read)

    assert_empty(loaded.lines)
  end
end
