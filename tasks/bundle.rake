# frozen_string_literal: true

require_relative("frozen_bundles")
require_relative("projects_bundle")

namespace :bundle do
  desc "Fail when a frozen install, as CI runs it, would refuse the lockfile of a bundle that CI installs"
  task :frozen do
    # An environment hash, not a "NAME=value command" string: Ruby on Windows
    # runs that string as a program named BUNDLE_FROZEN=true. Ruby wants
    # string keys in the hash, which RuboCop's Style/StringHashKeys forbids
    # in a literal.
    env = { BUNDLE_FROZEN: "true" }.transform_keys(&:to_s)
    sh(env, "bundle", "install", "--local")

    faults = FrozenBundles.faults(Dir.pwd)
    abort(faults.values.join("\n")) unless faults.empty?
  end

  desc "Install the bundle for the Ruby that the tests' projects run on, which PYM_PROJECT_RUBY names, if any"
  task :projects do
    ruby = ENV.fetch("PYM_PROJECT_RUBY", "")
    next if ruby.strip.empty?

    # Frozen, so that the install never rewrites Gemfile.lock, and outside
    # this process's bundle, whose RUBYOPT would load the Bundler of the
    # Ruby that runs Rake.
    env = { BUNDLE_FROZEN: "true" }.transform_keys(&:to_s)
    Bundler.with_original_env { sh(env.merge(ProjectsBundle.path(ruby, ENV.to_h)), *ProjectsBundle.command(ruby)) }
  end
end

# The tests start their projects on that Ruby, with the gems that it installed.
Rake::Task.define_task("test:core": "bundle:projects")
