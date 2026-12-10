# frozen_string_literal: true

require_relative "support/workflow_files"
require_relative "test_helper"

# How the platform gems that Cutter publishes in a release get from gates.yml
# to ci.yml's release job. Fledge builds an app only for the platform it runs
# on, so each platform's app job packs and checks that platform's gem, and the
# gems job gathers them into the one artifact that Cutter publishes.
class ReleaseGemsWorkflowTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  VERSIONED_RUN = "inputs.version != ''"
  APP_LOCKFILE = File.expand_path("../packaging/app/Gemfile.lock", __dir__)
  private_constant(:VERSIONED_RUN, :APP_LOCKFILE)

  def test_the_release_job_takes_the_artifact_the_gems_job_gathers
    assert_equal([workflow("ci.yml").dig("jobs", "release", "with", "artifact")], merge.values_at("name"))
  end

  def test_the_gems_job_waits_for_every_platforms_app_job
    assert_equal(["app"], job("gems")["needs"])
  end

  def test_the_gems_job_gathers_the_artifact_of_each_platforms_app_job
    pattern = merge["pattern"]

    assert(uploads.all? { |name| File.fnmatch(pattern, name) }, "#{pattern} misses one of #{uploads}")
  end

  # The app carries the gems that its lockfile locks for its platform, so a
  # platform without an app job has no gem, and one the lockfile lacks has no
  # gems to carry.
  def test_the_app_job_builds_a_gem_for_each_platform_that_the_apps_lockfile_locks
    assert_equal((locked_platforms - ["ruby"]).sort, platforms.sort)
  end

  # Fledge builds a musl app only on a musl Linux, so those two build in
  # Alpine containers, and every other platform on its runner.
  def test_the_musl_platforms_and_no_other_build_in_alpine
    alpine = matrix.filter_map { |entry| entry["platform"] if entry["alpine"] }

    assert_equal(platforms.grep(/-musl\z/).sort, alpine.sort)
    scripts = app_steps.filter_map { |step| step["run"] }

    assert_equal(["sh packaging/alpine.sh", "sh packaging/alpine.sh unchecked"], scripts.grep(/alpine/))
  end

  def test_each_app_job_uploads_the_gem_that_gem_rb_packs
    assert_equal("tmp/app/gem/*.gem", upload.dig("with", "path"))
  end

  # Cutter publishes the platform gems alone: no job builds the gem that
  # pym.gemspec describes without the app.
  def test_no_job_of_the_gates_builds_the_gem_without_the_app
    steps = workflow("gates.yml")["jobs"].values.flat_map { |gates_job| gates_job["steps"] }
    runs = steps.filter_map { |step| step["run"] }

    assert_empty(runs.grep(/gem build/))
  end

  # build.rb gives the app the version in lib/pym/version.rb, and gem.rb the
  # gem, so the run's version has to be there first.
  def test_a_run_with_a_version_writes_it_before_build_rb
    writes = app_steps.index { |step| step["if"] == VERSIONED_RUN && step["run"].include?("lib/pym/version.rb") }

    assert_operator(writes, :<, step_running("build.rb"))
  end

  # A gem that Fledge compiles needs the glibc of the computer that built the
  # app, so each glibc Linux gem is built where glibc is the oldest that
  # Fledge's runtime runs on, in the image for its processor, which the digest
  # fixes, and no other platform's job runs in a container.
  def test_each_glibc_linux_app_job_runs_in_manylinux_2_28_by_its_digest
    assert_includes(job("app")["container"], "matrix.container")
    assert_equal(%w[x86_64-linux aarch64-linux], containers.keys)
    containers.each do |platform, image|
      cpu = platform.delete_suffix("-linux")

      assert_match(%r{\Aquay\.io/pypa/manylinux_2_28_#{cpu}:[\w.-]+@sha256:\h{64}\z}, image)
    end
  end

  def test_a_run_with_a_version_checks_the_gems_version_after_gem_rb
    checks = app_steps.rindex { |step| step["if"] == VERSIONED_RUN }

    assert_operator(checks, :>, step_running("gem.rb"))
  end

  # The version reaches the scripts through the environment, so nothing of it
  # is pasted into a script's text.
  def test_the_version_reaches_each_step_that_reads_it_through_the_environment
    steps = app_steps.select { |step| step["if"] == VERSIONED_RUN }

    assert_equal([{ VERSION: "${{ inputs.version }}" }] * 2, steps.map { |step| step["env"].transform_keys(&:to_sym) })
    refute(steps.any? { |step| step["run"].include?("${{") })
  end

  def test_the_gates_take_the_version_from_the_version_job_of_ci
    assert_equal(
      ["${{ needs.version.outputs.version }}", ["version"]],
      [workflow("ci.yml").dig("jobs", "gates", "with", "version"), workflow("ci.yml").dig("jobs", "gates", "needs")]
    )
    assert(workflow("gates.yml")[true].dig("workflow_call", "inputs").key?("version"))
  end

  private def job(name)
    workflow("gates.yml").dig("jobs", name)
  end

  private def app_steps
    job("app")["steps"]
  end

  private def step_running(script)
    app_steps.index { |step| step["run"]&.include?(script) }
  end

  private def merge
    job("gems")["steps"].first["with"]
  end

  private def upload
    app_steps.find { |step| step["uses"]&.start_with?("actions/upload-artifact@") }
  end

  private def matrix
    job("app").dig("strategy", "matrix", "include")
  end

  # The image of each platform whose app job runs in a container.
  private def containers
    in_containers = matrix.select { |entry| entry["container"] }
    in_containers.to_h { |entry| entry.values_at("platform", "container") }
  end

  private def platforms
    matrix.map { |entry| entry["platform"] }
  end

  private def locked_platforms
    Bundler::LockfileParser.new(File.read(APP_LOCKFILE)).platforms.map(&:to_s)
  end

  # The name of the artifact that each platform's app job uploads.
  private def uploads
    platforms.map { |platform| upload.dig("with", "name").sub("${{ matrix.platform }}", platform) }
  end
end
