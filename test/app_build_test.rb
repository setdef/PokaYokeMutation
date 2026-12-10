# frozen_string_literal: true

require_relative "support/app_build"
require_relative "test_helper"
require "yaml"

# The steps that count as building and packing the orchestrator's app are the
# steps that CiRunnersTest lets a job on a macOS or ARM runner take.
class AppBuildTest < Minitest::Test
  parallelize_me!

  # The build of the steps that +yaml+ lists.
  def build(yaml)
    AppBuild.new(YAML.safe_load(yaml))
  end

  def test_a_job_of_the_actions_that_fetch_and_keep_files_only_builds
    assert_predicate(build(<<~YAML), :only?)
      - uses: actions/checkout@abc # v7
      - uses: jdx/mise-action@abc # v5
      - uses: actions/upload-artifact@abc # v7
    YAML
  end

  def test_a_step_of_another_action_is_not_building
    refute_predicate(build("[{ uses: some/other-action@abc }]"), :only?)
  end

  def test_steps_that_run_the_scripts_that_build_and_pack_only_build
    assert_predicate(build(<<~YAML), :only?)
      - run: mise x -- bundle install && mise x -- bundle exec ruby build.rb
      - run: mise x ruby@4.0 -- ruby packaging/gem.rb
      - run: sh packaging/alpine.sh unchecked
    YAML
  end

  def test_a_step_that_runs_the_gem_is_not_building_and_is_checking
    steps = build("[{ run: 'mise x ruby@4.0 -- ruby packaging/check.rb' }, { run: 'sh packaging/alpine.sh' }]")

    refute_predicate(steps, :only?)
    assert_predicate(steps, :checks?)
  end

  def test_steps_that_run_nothing_of_the_gem_do_not_check
    refute_predicate(build("[{ uses: actions/checkout@abc }, { run: 'ruby packaging/gem.rb' }]"), :checks?)
  end

  def test_a_job_with_no_steps_only_builds_and_checks_nothing
    assert_predicate(build("[]"), :only?)
    refute_predicate(build("[]"), :checks?)
  end

  def test_a_step_with_the_version_in_its_environment_is_not_building_for_that
    refute_predicate(build("[{ env: { VERSION: x }, run: bundle exec rake }]"), :only?)
  end

  def test_a_command_that_only_names_a_script_is_not_building
    refute_predicate(build("[{ run: 'echo build.rb && bundle exec rake' }]"), :only?)
  end

  def test_a_command_that_follows_a_script_is_not_building
    refute_predicate(build("[{ run: 'mise x ruby@4.0 -- ruby packaging/gem.rb; bundle exec rake' }]"), :only?)
  end

  def test_a_step_that_writes_the_version_only_builds
    assert_predicate(build(<<~'YAML'), :only?)
      - run: |
          printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "::error::Not a version"; exit 1; }
          sed -i.orig "s/VERSION = \".*\"/VERSION = \"$VERSION\"/" lib/pym/version.rb
          rm lib/pym/version.rb.orig
    YAML
  end

  def test_a_step_that_checks_the_version_only_builds
    assert_predicate(build(<<~YAML), :only?)
      - run: |
          built=(tmp/app/gem/"pym-$VERSION"-*.gem)
          [ -f "${built[0]}" ] || { echo "::error::No gem"; exit 1; }
    YAML
  end

  def test_a_message_that_starts_a_command_is_not_building
    steps = build(<<~YAML)
      - run: |
          [ -f "${built[0]}" ] || { echo "::error::$(bundle exec rake)"; exit 1; }
    YAML

    refute_predicate(steps, :only?)
  end

  def test_a_message_that_runs_a_command_in_backticks_is_not_building
    steps = build(<<~YAML)
      - run: |
          [ -f "${built[0]}" ] || { echo "::error::`bundle exec rake`"; exit 1; }
    YAML

    refute_predicate(steps, :only?)
  end

  def test_a_message_that_names_the_version_is_building
    assert_predicate(build(<<~YAML), :only?)
      - run: |
          [ -f "${built[0]}" ] || { echo "::error::No pym-$VERSION gem"; exit 1; }
    YAML
  end

  def test_a_line_that_follows_a_version_check_is_not_building
    steps = build(<<~'YAML')
      - run: |
          printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "::error::No"; exit 1; }; bundle exec rake
    YAML

    refute_predicate(steps, :only?)
  end
end
