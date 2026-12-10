# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/steep_check")

# Checks the command and the environment with which the gate runs Steep's type
# check: one worker for each physical core, which Steep picks only where CI
# isn't set, and YJIT on.
class SteepCheckTest < Minitest::Test
  parallelize_me!

  def test_the_command_names_the_number_of_workers
    assert_equal(%w[bundle exec steep check --jobs=6], SteepCheck.command(6))
  end

  def test_the_command_asks_for_one_worker_for_each_physical_core_by_default
    assert_equal("--jobs=#{Concurrent.physical_processor_count}", SteepCheck.command.last)
  end

  def test_the_environment_turns_yjit_on
    assert_equal({ RUBY_YJIT_ENABLE: "1" }, SteepCheck::ENVIRONMENT.transform_keys(&:to_sym))
  end
end
