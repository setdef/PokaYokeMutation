# frozen_string_literal: true

require_relative("../test_helper")
require_relative("gem_home")
require_relative("locked_gems")
require_relative("projects_ruby")
require_relative("run_progress")
require "bundler"
require "fileutils"

# The bundle of an example project of docs/examples, installed into a folder
# that the test makes, with the gems at the versions that the suite's bundle
# locks. The install takes them from the gem files of the suite's bundle, so
# it never reaches the network.
#
# The example's processes get every Bundler setting from the environment
# that #environment gives. Bundler ranks a setting in a project's
# `.bundle/config` above the same setting in the environment, so in a clone
# of this repository whose `.bundle/config` holds a path, Bundler installs
# the suite's gems in another folder than the BUNDLE_PATH that the example's
# processes inherit, and that folder may hold none of them. So #environment
# unsets each BUNDLE_ and BUNDLER_ variable that the processes would
# inherit, and points Bundler at empty folders in the test's folder for the
# example's `.bundle/config` and for the user's.
class ExampleBundle
  # +inherited+ holds the variables that the example's processes would
  # inherit, which a test of this class gives in place of this process's.
  def initialize(folder, inherited = ENV)
    @folder = folder
    @inherited = inherited
  end

  # Installs the gems that the Gemfile in +root+ lists, if it has one. The
  # wait watches the folder of the bundle as well as +root+, because Bundler
  # unpacks the gems and builds their extensions there, and changes +root+
  # only as it writes Gemfile.lock, once it has installed them. On a busy
  # computer an install that builds Prism from its gem file took more than
  # the RunLimits' stalled seconds, and a wait that watched +root+ alone
  # ended it.
  def install(root)
    gemfile = File.join(root, "Gemfile")
    return unless File.exist?(gemfile)

    FileUtils.mkdir_p(cache)
    FileUtils.cp(LockedGems.specs(listed(gemfile)).map(&:cache_file), cache)
    # Bundler may take a default gem of the projects' Ruby that is newer than
    # the suite's version, which has no gem file, so the install leaves the
    # cache as it is rather than copy every gem of the bundle into it.
    command = ProjectsRuby.gems.bundle_command("install", "--local", "--no-cache")
    GemHome.run(environment, command, chdir: root, progress: RunProgress.new([root, @folder]))
  end

  # The variables of a process of the example: each BUNDLE_ and BUNDLER_
  # variable that the process would inherit, unset, then the paths in the
  # folder where Bundler keeps the gems, their gem files, and the project's
  # and the user's settings. A spawn takes only names as strings, and nil
  # unsets a variable.
  def environment
    gone = @inherited.keys.grep(/\A(?:BUNDLE|BUNDLER)_/).to_h { |name| [name, nil] }
    own = {
      BUNDLE_PATH: File.join(@folder, "gems"),
      BUNDLE_CACHE_PATH: cache,
      BUNDLE_APP_CONFIG: File.join(@folder, "app"),
      BUNDLE_USER_HOME: File.join(@folder, "user"),
    }
    { **gone, **own.transform_keys(&:to_s) }
  end

  # The names of the gems that +gemfile+ lists, as Bundler reads them.
  private def listed(gemfile)
    gems = Bundler::Dsl.new
    gems.eval_gemfile(gemfile)
    gems.dependencies.map(&:name)
  end

  private def cache
    File.join(@folder, "cache")
  end
end
