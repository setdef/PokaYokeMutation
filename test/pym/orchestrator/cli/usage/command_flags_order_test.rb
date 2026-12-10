# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/runtime_process")

# Checks that flags and the words that aren't flags come in any order. A
# process of its own holds the environment variable that makes some parsers
# stop at the first word that isn't a flag.
class UsageCommandFlagsOrderTest < Minitest::Test
  parallelize_me!

  include RuntimeProcess

  PROGRAM = <<~RUBY
    require "pym/orchestrator/cli/usage/command_flags"
    module PokaYokeMutation
      flags = Orchestrator::CLI::Usage::CommandFlags.serve
      p([flags.parse(%w[socket --port 0]), flags.options])
    end
  RUBY
  private_constant(:PROGRAM)

  def test_a_flag_after_a_word_that_is_not_a_flag_is_a_flag_whatever_the_environment_holds
    environments = [{}, { POSIXLY_CORRECT: "1" }, { POSIXLY_CORRECT: "" }]

    assert_equal(
      [[%([["socket"], {"port" => 0}]\n), []]] * 3,
      environments.map { |environment| run_program(PROGRAM, environment, gems: ["ferro-usage_lib"]) }
    )
  end
end
