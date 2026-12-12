# frozen_string_literal: true

require_relative("test_helper")

require_relative("../tasks/usage_settings")

# Checks that pym.usage.kdl, which the gem ships and pym reads its words from,
# holds the options that rake usage:settings writes from pym's code.
class UsageSettingsTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  private_constant(:ROOT)

  def test_the_spec_holds_the_options_that_the_task_writes
    spec = File.read(File.join(ROOT, UsageSettings::PATH), encoding: Encoding::UTF_8)

    assert_equal(UsageSettings.of_pym.spec(spec), spec, "Run rake usage:settings to write the options again.")
  end
end
