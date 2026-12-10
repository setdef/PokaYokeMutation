# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on projects whose tests put the
# escape sequences that a terminal acts on in what they say, so that the text
# the run writes to standard error shows each of them as an escape.
class EndToEndProjectTextTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  SOURCE = '"\e]0;pwned\a\e[2J"'
  SHOWN = '\e]0;pwned\a\e[2J'
  LIB = { "lib/a.rb": "A = 1\n" }.freeze
  HELPER = "require \"minitest/autorun\"\n"
  FAILS = <<~RUBY.freeze
    require "test_helper"

    class ATest < Minitest::Test
      def test_a = flunk(#{SOURCE})
    end
  RUBY
  CRASHES = <<~RUBY.freeze
    require "test_helper"

    class ATest < Minitest::Test
      def test_a
        $stderr.puts(#{SOURCE})
        exit!(3)
      end
    end
  RUBY
  RAISES = <<~RUBY.freeze
    require "minitest/autorun"

    $stderr.puts(#{SOURCE})
    raise(#{SOURCE})
  RUBY
  private_constant(:CRASHES, :FAILS, :HELPER, :LIB, :RAISES, :SHOWN, :SOURCE)

  def run_with_tests(test_helper, test_file)
    files = { **LIB, "test/test_helper.rb": test_helper, "test/a_test.rb": test_file }
    run_in_copy(files, "--minitest.test-files", "test/a_test.rb")
  end

  def test_a_poka_yoke_that_fails_with_an_escape_sequence_in_its_message_shows_the_sequence_as_an_escape
    outcome = run_with_tests(HELPER, FAILS)

    assert_stopped_with(outcome, "the poka-yoke ATest#test_a rejected", "\n#{SHOWN}\n")
  end

  def test_a_poka_yoke_that_ends_its_process_after_writing_an_escape_sequence_shows_the_sequence_as_an_escape
    outcome = run_with_tests(HELPER, CRASHES)

    assert_stopped_with(outcome, "The green rabbit test's process exited with status 3", "\n#{SHOWN}\n")
  end

  def test_a_test_helper_that_raises_with_an_escape_sequence_shows_the_sequence_as_an_escape
    outcome = run_with_tests(RAISES, "require \"test_helper\"\n")

    assert_stopped_with(outcome, "RuntimeError: #{SHOWN}", "The end of the process's standard error:\n#{SHOWN}\n")
  end

  def assert_stopped_with(outcome, *parts)
    assert_equal([2, ""], [outcome.status, outcome.out])
    parts.each { |part| assert_includes(outcome.err, part) }
    refute_match(/(?!\r?\n)[[:cntrl:]]/, outcome.err)
  end
end
