# frozen_string_literal: true

require_relative("../test_helper")

# The workflows that GitHub starts for a push to trunk. +workflows+ maps each
# file's name to what YAML.safe_load read, in which Psych reads the key +on+
# as true.
class TrunkPushes
  def initialize(workflows)
    @workflows = workflows
  end

  # The names of the workflows with a push event that has no branch filter,
  # or whose branch filter lets trunk through. GitHub starts a workflow
  # that filters only tags for no push to a branch. A filter on paths
  # counts as none, because a change to a path it names can be any commit.
  def names
    @workflows.keys.select { |name| starts?(push_of(@workflows[name][true])) }
  end

  # The push event's filters, which are empty for a push with none, or nil
  # when +events+ has no push. +events+ is the workflow's +on+: an event's
  # name, a list of names, or a mapping that may give a name no value.
  private def push_of(events)
    case events
    when Hash then events.key?("push") ? events["push"] || {} : nil
    else Array(events).include?("push") ? {} : nil
    end
  end

  private def starts?(push)
    return false unless push
    return listed?(push["branches"]) if push["branches"]
    return !listed?(push["branches-ignore"]) if push["branches-ignore"]

    !(push["tags"] || push["tags-ignore"])
  end

  # GitHub reads the patterns in order, and a pattern with a leading "!"
  # takes back what an earlier one matched.
  private def listed?(patterns)
    patterns.reduce(false) do |listed, pattern|
      excluding = pattern.start_with?("!")
      File.fnmatch(pattern.delete_prefix("!"), "trunk") ? !excluding : listed
    end
  end
end
