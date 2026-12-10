# frozen_string_literal: true

require_relative("../test_helper")
require "pym"

module PokaYokeMutation
  # Checks the module method that the app's program calls, in this process.
  # The command puts this process's signal handlers in place while it runs,
  # so the tests run apart from the tests that run in parallel.
  class PokaYokeMutationMainTest < Minitest::Test
    def test_an_unknown_command_goes_to_standard_error_with_status_two
      _, err = capture_io { assert_equal(2, PokaYokeMutation.main(["frobnicate"])) }

      assert_includes(err, %(Unknown command "frobnicate"))
    end

    # A refusal that only the reading of the spec makes, so the words went
    # through pym.usage.kdl.
    def test_reads_the_words_as_the_spec_gives_them
      _, err = capture_io { assert_equal(2, PokaYokeMutation.main(%w[verify -c4])) }

      assert_includes(err, "pym can't read a value joined to -c, as in -c4.")
    end

    def test_the_version_goes_to_standard_output
      out, = capture_io { assert_equal(0, PokaYokeMutation.main(["--version"])) }

      assert_equal("#{VERSION}\n", out)
    end
  end
end
