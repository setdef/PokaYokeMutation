# frozen_string_literal: true

require_relative("../test_helper")
require_relative("child_run")
require_relative("locked_gems")
require_relative("projects_ruby")
require_relative("run_progress")
require "concurrent/delay"
require "fileutils"
require "rbconfig"
require "tmpdir"

# A folder of installed gems, as `gem install` makes one, and the environment
# of a Ruby process outside any bundle that finds them. The gems that this
# process's bundle locks stay available to it as dependencies, so no install
# reaches the network.
#
# The folder holds a gem of a few lines at two versions, whose VERSION says
# which one a process loaded. A project that locks the older one gets it only
# from a process that sets up its bundle, because RubyGems alone loads the
# newest. The class also builds the gem that pym.gemspec describes, for a
# project's bundle (see LocalBundle).
class GemHome
  ROOT = File.expand_path("../..", __dir__)
  FIXTURE = "pym_locked_fixture"
  LOCKED = "1.0.0"
  NEWER = "2.0.0"
  private_constant(:FIXTURE, :LOCKED, :NEWER, :ROOT)

  # The command of a run that failed, with what it wrote.
  class Failure < StandardError
  end

  def self.run(environment, command, **)
    out, err, status = ChildRun.capture3(environment, *command, **)
    raise(Failure, "#{command.join(' ')} failed:\n#{out}#{err}") unless status.success?
  end

  def self.gem_command(*words)
    ProjectsRuby.gems.gem_command(*words)
  end

  # The gem file of the working copy, built once for the whole suite, as a
  # release builds it, into a folder that goes when the suite ends.
  BUILT = Concurrent::Delay.new do
    folder = Dir.mktmpdir("pym-gem-")
    Minitest.after_run { FileUtils.remove_entry(folder, true) }
    File.join(folder, "pym.gem").tap do |path|
      run({}, gem_command("build", "pym.gemspec", "--output", path), chdir: ROOT, progress: RunProgress.new([folder]))
    end
  end
  private_constant(:BUILT)

  def self.gem_file
    BUILT.value!
  end

  def self.install(folder)
    new(folder).tap { |home| [LOCKED, NEWER].each { |version| home.install_fixture(version) } }
  end

  def initialize(folder)
    @folder = folder
  end

  def environment
    gone = ENV.keys.grep(/\A(?:BUNDLE|BUNDLER)_/).push("RUBYLIB", "RUBYOPT").to_h { |name| [name, nil] }
    { **gone, GEM_HOME: @folder, GEM_PATH: paths.join(File::PATH_SEPARATOR) }.transform_keys(&:to_s)
  end

  def install_fixture(version)
    spec = Gem::Specification.new(FIXTURE, version) do |fixture|
      fixture.summary = "A gem whose version a test reads."
      fixture.authors = ["setdef"]
      fixture.files = ["lib/#{FIXTURE}.rb"]
    end
    write_gem(spec, "module PymLockedFixture\n  VERSION = #{version.dump}\nend\n")
  end

  def lock_gemfile(root, name = "Gemfile")
    pins = LockedGems.specs(%w[minitest]).map { |spec| "gem #{spec.name.dump}, \"= #{spec.version}\"" }
    gemfile = ["source \"https://rubygems.org\"", "gem #{FIXTURE.dump}, \"= #{LOCKED}\"", *pins, ""]
    File.write(File.join(root, name), gemfile.join("\n"))
    run(ProjectsRuby.gems.bundle_command("lock", "--local"), chdir: root, progress: RunProgress.new([root]))
  end

  private def run(command, **)
    GemHome.run(environment, command, **)
  end

  private def paths
    [@folder, ProjectsRuby.gems.search_path]
  end

  private def write_gem(spec, source)
    lib = File.join(@folder, "gems", spec.full_name, "lib")
    FileUtils.mkdir_p([lib, File.join(@folder, "specifications")])
    File.write(File.join(lib, "#{FIXTURE}.rb"), source)
    File.write(File.join(@folder, "specifications", "#{spec.full_name}.gemspec"), spec.to_ruby)
  end
end
