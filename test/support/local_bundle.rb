# frozen_string_literal: true

require_relative("../test_helper")
require_relative("child_run")
require_relative("gem_home")
require_relative("projects_ruby")
require_relative("run_progress")
require_relative("sample_projects")
require "fileutils"
require "rbconfig"
require "rubygems/package"
require "tmpdir"

# The bundle of a project whose Gemfile lists the gem `pym` and that
# locks a Prism below 1.7, installed as a user installs one with a
# BUNDLE_PATH: `bundle install` into a folder of the project's, from the gem
# files in its vendor/cache, so no install reaches the network.
#
# The gem files are the gem of the working copy, built as a release builds
# it, the Minitest and drb of this process's bundle, and a Prism 1.6.0 of a
# few lines, whose VERSION says that a process loaded it. No Prism of that
# version could parse Ruby 4.0, so an orchestrator that loaded it would fail.
class LocalBundle
  PRISM = "1.6.0"
  GEMS = %w[minitest drb].freeze
  private_constant(:PRISM, :GEMS)

  def initialize(root, gems)
    @root = root
    @gems = gems
  end

  def install
    fill_cache(File.join(@root, "vendor", "cache"))
    File.write(File.join(@root, "Gemfile"), gemfile)
    GemHome.run(
      environment(frozen: false),
      bundle("install", "--local"),
      chdir: @root,
      progress: RunProgress.new([@root])
    )
  end

  def exec(*words)
    out, err, status = ChildRun.capture3_in(@root, environment, bundle("exec", *words))
    [status.exitstatus, out, err]
  end

  # `pym verify` with the words, as the app runs the orchestrator, in the
  # project's root with the bundle's environment.
  def verify(*words)
    out, err, status = ChildRun.capture3_in(@root, environment, SampleProjects.orchestrator(*words))
    [status.exitstatus, out, err]
  end

  def environment(frozen: true)
    gone = ENV.keys.grep(/\A(?:BUNDLE|BUNDLER)_/).push("RUBYLIB", "RUBYOPT", "GEM_HOME", "GEM_PATH")
    gone = gone.to_h { |name| [name, nil] }
    { **gone, BUNDLE_PATH: @gems, BUNDLE_FROZEN: frozen.to_s }.transform_keys(&:to_s)
  end

  def bundle(*words)
    ProjectsRuby.gems.bundle_command(*words)
  end

  def built
    extensions = Dir.glob(File.join(@gems, "**", "extensions", "**", "*"))
    [*extensions, *Dir.glob(File.join(@gems, "**", "gems", "fiddle-*"))]
  end

  private def fill_cache(cache)
    FileUtils.mkdir_p(cache)
    FileUtils.cp(GEMS.map { |name| Gem.loaded_specs[name].cache_file }, cache)
    # Bundler looks for each gem file by the gem's full name.
    pym = Gem::Package.new(GemHome.gem_file).spec.full_name
    FileUtils.cp(GemHome.gem_file, File.join(cache, "#{pym}.gem"))
    build_prism(cache)
  end

  private def gemfile
    pins = GEMS.map { |name| "gem #{name.dump}, \"= #{Gem.loaded_specs[name].version}\"" }
    gems = ["gem \"pym\"", "gem \"prism\", \"= #{PRISM}\"", *pins]
    ["source \"https://rubygems.org\"", *gems, ""].join("\n")
  end

  private def build_prism(cache)
    Dir.mktmpdir("pym-prism-") do |folder|
      FileUtils.mkdir_p(File.join(folder, "lib"))
      File.write(File.join(folder, "lib", "prism.rb"), "module Prism\n  VERSION = #{PRISM.dump}\nend\n")
      File.write(File.join(folder, "prism.gemspec"), prism_spec.to_ruby)
      GemHome.run({}, GemHome.gem_command("build", "prism.gemspec"), chdir: folder, progress: RunProgress.new([folder]))
      FileUtils.mv(File.join(folder, "prism-#{PRISM}.gem"), cache)
    end
  end

  private def prism_spec
    Gem::Specification.new("prism", PRISM) do |prism|
      prism.summary = "A Prism that only says its version."
      prism.authors = ["setdef"]
      prism.files = ["lib/prism.rb"]
    end
  end
end
