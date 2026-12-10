# frozen_string_literal: true

require_relative("../test_helper")

# The steps of a job, read for whether the job builds and packs the
# orchestrator's app, as packaging/build.rb and packaging/gem.rb do, and
# whether it runs the packed gem, as packaging/check.rb does. A step is a
# mapping that YAML.safe_load read.
class AppBuild
  BUILD_ACTIONS = %w[actions/checkout jdx/mise-action actions/upload-artifact].freeze
  # The scripts that build and pack an app, which a step may start.
  BUILD_SCRIPTS = /\b(?:build|gem)\.rb\b|alpine\.sh unchecked\z/
  # The scripts that run the packed gem, which no step on those runners may
  # start.
  CHECK_SCRIPTS = /check\.rb|alpine\.sh\z/
  private_constant(:BUILD_ACTIONS, :BUILD_SCRIPTS, :CHECK_SCRIPTS)

  def initialize(steps)
    @steps = steps
  end

  # True when every step builds and packs.
  def only?
    @steps.all? { |step| building?(step) }
  end

  # True when a step runs the packed gem.
  def checks?
    @steps.any? { |step| checking?(step) }
  end

  private def checking?(step)
    step["run"].to_s.match?(CHECK_SCRIPTS)
  end

  private def building?(step)
    return BUILD_ACTIONS.include?(step["uses"].split("@").first) if step["uses"]

    !checking?(step) && (step["run"].match?(BUILD_SCRIPTS) || step.dig("env", "VERSION"))
  end
end
