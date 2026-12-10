# frozen_string_literal: true

require_relative "support/trunk_pushes"
require_relative "test_helper"
require "yaml"

# The workflows that a push to trunk starts are the ones that CiRunnersTest
# counts the Windows jobs of.
class TrunkPushesTest < Minitest::Test
  parallelize_me!

  # The names of the workflows that a push to trunk starts, among the
  # workflows whose `on` is given in YAML, by name.
  def started(**triggers)
    workflows = triggers.to_h { |name, yaml| [name.to_s, YAML.safe_load("on: #{yaml}\njobs: {}")] }
    TrunkPushes.new(workflows).names
  end

  def test_a_push_with_branches_that_match_trunk_starts_the_workflow
    assert_equal(%w[a], started(a: "{ push: { branches: [trunk] } }"))
  end

  def test_a_push_with_branches_that_do_not_match_trunk_starts_nothing
    assert_empty(started(a: "{ push: { branches: [main, 'release/**'] } }"))
  end

  def test_a_push_with_branches_and_tags_starts_the_workflow_for_its_branches
    assert_equal(%w[a], started(a: "{ push: { branches: [trunk], tags: ['v*'] } }"))
  end

  def test_a_push_with_only_tags_starts_nothing
    assert_empty(started(a: "{ push: { tags: ['v*'] } }"))
  end

  def test_a_push_with_only_paths_starts_the_workflow
    assert_equal(%w[a], started(a: "{ push: { paths: ['lib/**'] } }"))
  end

  def test_a_workflow_with_other_events_is_not_started
    assert_empty(started(a: "{ pull_request: { branches: [trunk] } }"))
  end

  def test_a_push_named_as_a_string_starts_the_workflow
    assert_equal(%w[a], started(a: "push"))
  end

  def test_a_list_of_events_with_push_starts_the_workflow
    assert_equal(%w[a], started(a: "[pull_request, push]"))
  end

  def test_a_list_of_events_without_push_starts_nothing
    assert_empty(started(a: "[pull_request, workflow_dispatch]"))
  end

  def test_a_push_with_no_value_starts_the_workflow
    assert_equal(%w[a], started(a: "{ push: }"))
  end

  def test_a_push_with_branches_to_ignore_starts_the_workflow_unless_they_match_trunk
    assert_equal(%w[a], started(a: "{ push: { branches-ignore: ['release/**'] } }"))
    assert_empty(started(a: "{ push: { branches-ignore: [trunk] } }"))
  end

  def test_a_push_with_only_tags_to_ignore_starts_nothing
    assert_empty(started(a: "{ push: { tags-ignore: ['v*'] } }"))
  end

  def test_a_branch_that_a_later_pattern_excludes_starts_nothing
    assert_empty(started(a: "{ push: { branches: ['**', '!trunk'] } }"))
    assert_equal(%w[a], started(a: "{ push: { branches: ['!trunk', '**'] } }"))
  end

  def test_the_names_keep_the_order_of_the_workflows
    assert_equal(%w[b a], started(b: "{ push: { branches: ['**'] } }", a: "{ push: { branches: [trunk] } }"))
  end
end
