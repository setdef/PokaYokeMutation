# frozen_string_literal: true

require_relative("../test_helper")

# The steps of a job, read for whether the job builds and packs the
# orchestrator's app, as packaging/build.rb and packaging/gem.rb do, and
# whether it runs the packed gem, as packaging/check.rb does. A step is a
# mapping that YAML.safe_load read.
#
# A step that runs a script builds only when each line of the script is
# one of the commands below, whole. A job on these runners may not run a
# line that merely names a script, or that has another command beside one.
class AppBuild
  BUILD_ACTIONS = %w[actions/checkout jdx/mise-action actions/upload-artifact].freeze
  BUILD_COMMANDS = [
    /\A(?:mise x -- bundle install && )?mise x -- bundle exec ruby build\.rb\z/,
    %r{\Amise x ruby@[\d.]+ -- ruby packaging/gem\.rb\z},
    %r{\Ash packaging/alpine\.sh unchecked\z},
  ].freeze
  # The lines that give the gem the version of the run, and check that it
  # got there.
  VERSION_LINES = <<~'LINES'.lines(chomp: true).freeze
    sed -i.orig "s/VERSION = \".*\"/VERSION = \"$VERSION\"/" lib/pym/version.rb
    rm lib/pym/version.rb.orig
    built=(tmp/app/gem/"pym-$VERSION"-*.gem)
  LINES
  # The lines of those steps that stop the run with an error message: the
  # start of each, then a message of words that may name the version but
  # start no command, then the end they share.
  GUARD_END = /(?:[^"$`\\]|\$VERSION\b)*"; exit 1; \}\z/
  VERSION_GUARDS = <<~'LINES'.lines(chomp: true).map { |start| /\A#{Regexp.escape(start)}#{GUARD_END}/ }.freeze
    printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "::error::
    [ -f "${built[0]}" ] || { echo "::error::
  LINES
  # The scripts that run the packed gem, which no step on those runners may
  # start.
  CHECK_SCRIPTS = /check\.rb|alpine\.sh\z/
  private_constant(:BUILD_ACTIONS, :BUILD_COMMANDS, :VERSION_LINES, :GUARD_END, :VERSION_GUARDS, :CHECK_SCRIPTS)

  def initialize(steps)
    @steps = steps
  end

  # True when every step builds and packs.
  def only?
    @steps.all? { |step| building?(step) }
  end

  # True when a step runs the packed gem.
  def checks?
    @steps.any? { |step| checking?(step["run"].to_s) }
  end

  private def checking?(script)
    script.match?(CHECK_SCRIPTS)
  end

  private def building?(step)
    return BUILD_ACTIONS.include?(step["uses"].split("@").first) if step["uses"]

    step["run"].lines(chomp: true).all? { |line| permitted?(line) }
  end

  private def permitted?(line)
    BUILD_COMMANDS.any? { |command| command.match?(line) } ||
      VERSION_LINES.include?(line) ||
      VERSION_GUARDS.any? { |guard| guard.match?(line) }
  end
end
