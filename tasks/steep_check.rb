# frozen_string_literal: true

require "concurrent"

# The command and the environment with which the gate runs Steep's type check.
#
# Where CI is set in the environment, as every CI runner and many build machines
# do, Steep 2.1 starts two type-check workers unless it is given +--jobs+,
# and says that it does so to stay under a small runner's memory. On a Linux
# machine with 12 physical cores, the check took 177 s with two workers and 60
# s with twelve, whose largest held 304 MB. So the gate passes the number that
# Steep picks where CI isn't set: one worker for each physical core. Each
# worker type checks its share of the files against every signature, so the
# number changes how long the check takes, not what it finds.
#
# The environment turns YJIT on in the process that starts the workers, and
# the workers inherit it; with it, the same check took 47 s. A Ruby built
# without YJIT ignores the setting.
#
# === Examples
#
#   SteepCheck.command(12) # => ["bundle", "exec", "steep", "check", "--jobs=12"]
#   SteepCheck::ENVIRONMENT # => {"RUBY_YJIT_ENABLE" => "1"}
module SteepCheck
  # The environment of the type check: YJIT on. Rake's +sh+ takes its keys as
  # strings, which RuboCop's Style/StringHashKeys forbids in a literal.
  ENVIRONMENT = { RUBY_YJIT_ENABLE: "1" }.transform_keys(&:to_s).freeze
  public_constant(:ENVIRONMENT)

  # The words of the command that type checks every target of the Steepfile
  # with +workers+ workers, one for each physical core unless given.
  def self.command(workers = Concurrent.physical_processor_count)
    ["bundle", "exec", "steep", "check", "--jobs=#{workers}"]
  end
end
