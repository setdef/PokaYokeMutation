# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../test_helper")
require_relative("child_run")
require_relative("ci_environments")
require_relative("folder_removal")
require_relative("gem_home")
require_relative("locked_gems")
require_relative("project_files")
require_relative("projects_ruby")
require_relative("rspec_environment")
require_relative("run_limits")
require_relative("shared_run")
require "bundler"
require "fileutils"
require "json"
require "rbconfig"
require "tmpdir"

# Copies a project of test/fixtures into a folder of its own and runs
# `pym verify` in the copy as a user runs it, in a fresh process, so no test
# changes a fixture. What a project can be is in ProjectFiles.
module SampleProjects
  ROOT = File.expand_path("../..", __dir__)
  COMMAND = [*PymPaths::COMMAND, "verify", *RunLimits::CONCURRENCY].freeze
  # Required by the command before it starts, this makes Ruby answer as it
  # does on a system with no fork, as Windows is.
  WITHOUT_FORK = File.join(ROOT, "test", "fixtures", "without_fork.rb")
  BUG_REPORT = /stopped because of a bug/
  private_constant(:BUG_REPORT, :ROOT, :COMMAND)
  public_constant(:WITHOUT_FORK)

  Outcome = Data.define(:status, :out, :err, :report, :leftovers)
  private_constant(:Outcome)

  # The runs that tests share, by what they run, for the whole suite.
  SHARED = Hash.new { |runs, key| runs[key] = SharedRun.new }
  SHARING = Mutex.new
  private_constant(:SHARED, :SHARING)

  # The environment of the command: this process's, with `TMPDIR` set to
  # `temporary` and `env` added, without the bundle's setup (see ChildRun), and
  # with no mark of a CI provider, so that a run takes the provider that its
  # `env` names whatever system runs the test. A spawn takes only names as
  # strings.
  def command_environment(temporary, env = {})
    { **CIEnvironments::CLEARED, TMPDIR: temporary, **env }.transform_keys(&:to_s)
  end

  # A project that has RSpec's configuration runs with none of the machine's
  # RSpec settings (see RSpecEnvironment).
  def run_in_copy(project, *flags, temporary: nil, env: {}, requires: [])
    in_copy(project) do |root|
      yield(root) if block_given?
      RSpecEnvironment.around(ProjectFiles.parts(project), env) do |settings|
        variables = command_environment(temporary || Dir.tmpdir, settings)
        out, err, status = ChildRun.capture3_in(root, variables, [*requiring(requires), *flags], temporary)
        Outcome.new(status.exitstatus, out, err, report_in(root), temporary && Dir.children(temporary))
      end
    end
  end

  # The outcome of the command in a copy of `project` with the flags, with
  # Ruby told to require each of `requires` first, and with a temporary
  # folder of its own, after the block, if given one, has run with the root
  # of the copy. Every test that asks for the same run gets the outcome of one
  # run, so tests that check different things of one run start one between
  # them. Two blocks can't be told apart, so a block comes with `prepared_by`,
  # a value that is the same for two asks only when their blocks do the same,
  # and a block without one is refused.
  def shared_run(project, *flags, requires: [], env: {}, prepared_by: nil, &)
    raise(ArgumentError, "A block that prepares the copy needs prepared_by.") if block_given? && !prepared_by

    shared = SHARING.synchronize { SHARED[[project, flags, requires, env, prepared_by]] }
    shared.outcome do
      FolderRemoval.temporary("pym-end-to-end-temporary-") do |temporary|
        run_in_copy(project, *flags, temporary:, requires:, env:, &)
      end
    end
  end

  # `pym verify` as the app runs it, with the words, and with the gems of
  # the orchestrator on its own command line, for a run in an environment of
  # the project's: a RUBYLIB would reach every process of the project's too.
  def self.orchestrator(*words)
    gems = LockedGems.specs(%w[prism refract regexp_parser ferro-usage_lib ferro-kdl]).map(&:name)
    folders = ProjectsRuby::SUITE.require_paths(gems).flat_map { |folder| ["-I", folder] }
    [*PymPaths::RUBY, *folders, PymPaths::PROGRAM, "verify", *RunLimits::CONCURRENCY, *words]
  end

  # The outcome of `pym verify` with the flags in a copy of `project` whose
  # Gemfile names `pym`, in the environment of a user whose project's bundle
  # is installed into a BUNDLE_PATH.
  def run_in_bundle(project, *flags, from_copy: {})
    in_copy(project) do |root|
      File.write(File.join(root, "Gemfile"), gemfile(from_copy))
      command = SampleProjects.orchestrator(*flags)
      out, err, status = ChildRun.capture3_in(root, bundle_environment(root), command)
      yield(Outcome.new(status.exitstatus, out, err, report_in(root), nil), root)
    end
  end

  # The outcome of `pym verify` with the flags in a copy of `project` whose
  # Gemfile, named `gemfile`, locks gems that `gem install` put in a folder,
  # in the environment of a user of that folder, outside any bundle.
  def run_outside_bundle(project, *flags, gemfile: "Gemfile", env: {})
    home = installed_gems
    in_copy(project) do |root|
      home.lock_gemfile(root, gemfile)
      variables = home.environment.merge({ **CIEnvironments::CLEARED, **env }.transform_keys(&:to_s))
      out, err, status = ChildRun.capture3_in(root, variables, SampleProjects.orchestrator(*flags))
      yield(Outcome.new(status.exitstatus, out, err, report_in(root), nil), root)
    end
  end

  # The gem folder that `gem install` made, which the tests of
  # run_outside_bundle share, made once for the whole suite and deleted when
  # it ends. No test changes it.
  private def installed_gems
    shared = SHARING.synchronize { SHARED[:installed_gems] }
    shared.outcome do
      folder = Dir.mktmpdir("pym-gems-")
      Minitest.after_run { FileUtils.remove_entry(folder, true) }
      GemHome.install(folder)
    end
  end

  # Fails when `err` holds the report that the command writes for a bug in
  # itself, or any of the +leaks+ (the error a user is to be spared). The
  # report is matched by its own first words, which no name of a temporary
  # folder or a path can spell.
  def refute_bug_report(err, *leaks)
    refute_match(Regexp.union(BUG_REPORT, *leaks), err)
  end

  def in_copy(project)
    FolderRemoval.temporary("pym-end-to-end-") do |root|
      ProjectFiles.lay_down(root, project)
      yield(root)
    end
  end

  private def requiring(paths)
    [COMMAND.first, *paths.flat_map { |path| ["-r", path] }, *COMMAND.drop(1)]
  end

  private def gemfile(from_copy = {})
    locked = LockedGems.specs(%w[minitest prism]).reject { |spec| from_copy.key?(spec.name.to_sym) }
    pins = locked.map { |spec| "gem #{spec.name.dump}, \"= #{spec.version}\"" }
    paths = from_copy.map { |name, path| "gem #{name.to_s.dump}, path: #{path.dump}" }
    ["source \"https://rubygems.org\"", "gem \"pym\", path: #{ROOT.dump}", *pins, *paths, ""].join("\n")
  end

  private def bundle_environment(root)
    own = { BUNDLE_GEMFILE: File.join(root, "Gemfile"), BUNDLE_PATH: gems_folder, BUNDLE_FROZEN: "false" }
    gone = %i[BUNDLE_LOCKFILE BUNDLER_SETUP GEM_HOME RUBYLIB RUBYOPT].to_h { |name| [name, nil] }
    # Bundler keeps the environment from before this process's `bundle exec`
    # in BUNDLER_ORIG_ variables, and a `bundle exec` that finds them takes
    # them for its own, so the command's would give way to this process's.
    kept = ENV.keys.grep(/\ABUNDLER_ORIG_/).to_h { |name| [name, nil] }
    { **CIEnvironments::CLEARED, **own, **users_ruby, **gone }.transform_keys(&:to_s).merge(kept)
  end

  # The user's Ruby is the projects': what `pym` starts again outside the
  # bundle finds its gems where that Ruby installed them, and that Ruby comes
  # first on the PATH, where the script that RubyGems writes for `pym` looks
  # for `ruby`.
  private def users_ruby
    gems = ProjectsRuby.gems
    { GEM_PATH: gems.search_path, PATH: [File.dirname(gems.ruby), ENV.fetch("PATH", "")].join(File::PATH_SEPARATOR) }
  end

  # Where this process's bundle keeps its gems, as an absolute path, when it
  # has a folder of its own for them: a relative BUNDLE_PATH would otherwise be
  # taken from the folder of the project that a run starts in.
  private def gems_folder
    explicit = Bundler.settings.path.explicit_path
    explicit && File.expand_path(explicit, Bundler.root)
  end

  private def report_in(root)
    path = File.join(root, "reports", "mutation", "mutation.json")
    JSON.parse(File.read(path)) if File.exist?(path)
  end
end
