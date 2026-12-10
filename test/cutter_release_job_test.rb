# frozen_string_literal: true

require_relative "support/workflow_expression"
require_relative "support/workflow_files"
require_relative "test_helper"
require "yaml"

# ci.yml's release job, which calls Cutter's release workflow after the gates.
# Cutter's release workflow releases a passing run on trunk whose changelog
# lists something new, and the run of a pushed tag. It checks that every
# other job of the run passed. The job's `if:` skips it on a bisect branch.
class CutterReleaseJobTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  CUTTER = "setdef/Cutter/.github/workflows/release.yml@"
  VERSION = "setdef/Cutter/.github/workflows/version.yml@"
  ROOT = File.expand_path("..", __dir__)
  private_constant(:CUTTER, :VERSION, :ROOT)

  def test_the_release_job_calls_cutters_release_workflow_pinned_by_commit
    jobs = workflow("ci.yml")["jobs"]

    assert_match(/\A#{Regexp.escape(CUTTER)}\h{40}\z/o, jobs.dig("release", "uses"))
  end

  # Cutter's release job releases a commit with no tag pushed only when the
  # version job ran Cutter at the same commit.
  def test_the_version_job_calls_cutter_at_the_commit_the_release_job_calls
    jobs = workflow("ci.yml")["jobs"]
    commit = jobs.dig("release", "uses")[/@(\h{40})\z/, 1]

    assert_equal("#{VERSION}#{commit}", jobs.dig("version", "uses"))
    assert_equal([%w[contents read]], jobs.dig("version", "permissions").to_a)
  end

  # The comment gives the release's version, which a SHA doesn't show.
  def test_cutter_is_pinned_by_commit_with_its_release_in_a_comment
    assert_match(/uses: #{Regexp.escape(CUTTER)}\h{40} # v\d+\.\d+\.\d+$/o, File.read(workflow_path("ci.yml")))
  end

  # Cutter's check of the run's jobs stops a tag's release and files an issue
  # only when the release job starts after a gate failed. The release
  # environment's branch rule refuses the bisect branches, where Cutter
  # publishes nothing.
  def test_the_release_job_starts_whatever_the_gates_did_unless_the_run_was_canceled_or_is_on_a_bisect_branch
    runs = {
      trunk: ["refs/heads/trunk", false],
      tag: ["refs/tags/v0.4.0", false],
      "canceled run": ["refs/heads/trunk", true],
      "bisect branch": ["refs/heads/bisect/#{'a' * 40}", false],
    }
    started = runs.transform_values { |ref, cancelled| release_starts?(github: { ref: }, cancelled:) }

    assert_equal(runs.keys.zip([true, true, false, false]).to_h, started)
  end

  # The key is a secret of the release environment alone, which the release
  # job names, so the job passes the secret by its name there.
  def test_the_release_job_gets_the_release_app
    release = workflow("ci.yml").dig("jobs", "release")

    assert_equal(
      [
        { "app-id": "${{ vars.RELEASE_APP_ID }}", "app-environment": "release" },
        { "app-private-key": "${{ secrets.RELEASE_APP_PRIVATE_KEY }}" },
      ],
      [release["with"].slice("app-id", "app-environment"), release["secrets"]]
        .map { |values| values.transform_keys(&:to_sym) }
    )
  end

  # Bundler refuses a frozen install when a lockfile and the gemspec disagree
  # on the version, so Cutter writes the version into each lockfile that
  # lists pym, as well as into lib/pym/version.rb.
  def test_cutter_keeps_the_version_file_and_each_lockfile_that_lists_pym
    lockfiles = Dir.glob("{Gemfile.lock,gemfiles/*.lock}", base: ROOT).select { |path| locked_pym(path).any? }
    expected = [{ path: "lib/pym/version.rb", kind: "version.rb" }] +
      lockfiles.map { |path| { path:, kind: "Gemfile.lock", name: "pym" } }

    assert_equal(expected, version_files)
  end

  # Cutter writes one version into every file in each version commit, and
  # Bundler refuses a frozen install of a lockfile that disagrees with
  # lib/pym/version.rb.
  def test_each_version_file_states_pyms_version_on_each_line_cutter_writes
    stated = version_files.to_h { |file| [file[:path], stated_versions(file)] }
    version = stated["lib/pym/version.rb"].first

    refute(stated.values.any?(&:empty?))
    assert_equal(stated.transform_values { |versions| [version] * versions.size }, stated)
  end

  # Cutter writes the version before the tag, so no command writes it after.
  def test_the_release_job_runs_no_record_command
    refute(workflow("ci.yml").dig("jobs", "release", "with").key?("record-command"))
  end

  # Cutter starts the workflow of the release job on trunk after it records a
  # release there, and the old workflow of the tag run is gone.
  def test_a_tag_is_released_by_the_run_of_ci_and_no_other_workflow_holds_cutters_job
    files = Dir.glob(workflow_path("*.yml"))
    holders = files.filter_map { |file| File.basename(file) if File.read(file).include?(CUTTER) }

    assert_equal(["ci.yml"], holders)
  end

  def test_the_release_job_has_the_permissions_cutter_needs_and_the_run_has_no_more
    ci = workflow("ci.yml")

    permissions = ci.dig("jobs", "release", "permissions")

    assert_equal([%w[actions write], %w[contents write], %w[issues write]], permissions.sort)
    assert_equal([%w[contents read]], ci["permissions"].to_a)
  end

  # Cutter cuts each release from a passing run on trunk, with no tag pushed.
  def test_a_passing_run_on_trunk_releases_its_commit
    assert(settings["release-without-tag"])
  end

  # The settings file holds the settings whose inputs Cutter deprecates, and
  # the job gives Cutter only what GitHub reads before any step runs.
  def test_the_release_job_gives_no_input_that_cutter_reads_from_its_settings_file
    inputs = workflow("ci.yml").dig("jobs", "release", "with")

    assert_equal(%w[app-environment app-id artifact], inputs.keys.sort)
    assert_equal("Poka-Yoke Mutation", settings["title"])
  end

  private def settings
    YAML.safe_load_file(File.join(ROOT, ".config", "cutter.yml"))
  end

  private def version_files
    settings["version-files"].filter_map { |file| file.transform_keys(&:to_sym) if file.key?("kind") }
  end

  private def stated_versions(file)
    return locked_pym(file[:path]) unless file[:kind] == "version.rb"

    File.read(File.join(ROOT, file[:path])).scan(/VERSION = "(.*)"/).flatten
  end

  # The versions that the lockfile at +path+ states for pym, under PATH and
  # under CHECKSUMS.
  private def locked_pym(path)
    File.read(File.join(ROOT, path)).scan(/^ {2}(?: {2})?pym \((.*)\)$/).flatten
  end

  private def release_starts?(context)
    condition = workflow("ci.yml").dig("jobs", "release", "if")[/\A\$\{\{(.*)\}\}\z/m, 1]
    WorkflowExpression.evaluate(condition, context)
  end
end
