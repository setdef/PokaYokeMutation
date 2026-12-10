# frozen_string_literal: true

require_relative("../test_helper")

# The workflows that GitHub starts for a push to trunk. +workflows+ maps each
# file's name to what YAML.safe_load read, in which Psych reads the key +on+
# as true.
class TrunkPushes
  def initialize(workflows)
    @workflows = workflows
  end

  # The names of the workflows with a push that has no filter, or whose
  # branches match trunk. A push with only tags starts none.
  def names
    @workflows.keys.select do |name|
      push = @workflows[name][true]["push"]
      push.is_a?(Hash) && (push["branches"] || (push["tags"] ? [] : ["**"])).any? { |glob| File.fnmatch(glob, "trunk") }
    end
  end
end
