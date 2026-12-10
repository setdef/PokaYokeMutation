# frozen_string_literal: true

require_relative("../support/run_limits")
require_relative("../support/tutorial_page")
require_relative("../test_helper")

# Whether the tutorial "Keep the miss rate down as the code changes" holds:
# its steps, taken in a copy of docs/examples/shop/changes, print each output
# that the page shows.
class KeepTheMissRateDownTest < Minitest::Test
  prepend RunLimits::SLOTS

  def test_each_command_prints_the_output_that_the_page_shows
    outputs = TutorialPage.of("tutorials/keep-the-miss-rate-down.md").outputs("shop/changes")

    refute_empty(outputs)
    outputs.each { |output| assert_includes("\n#{output.printed}", "\n#{output.shown}") }
  end
end
