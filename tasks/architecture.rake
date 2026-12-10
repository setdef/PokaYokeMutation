# frozen_string_literal: true

desc "Fail when a require_relative in lib/ crosses a line of its layout that .archunit.rb draws"
task :architecture do
  # ArchUnitRuby runs from a bundle of its own (gemfiles/architecture.gemfile),
  # outside the gate's, whose RUBYOPT would load the gate's Bundler. Frozen, so
  # that the install never rewrites the lockfile. An environment hash with
  # string keys, which RuboCop's Style/StringHashKeys forbids in a literal.
  env = { BUNDLE_GEMFILE: "gemfiles/architecture.gemfile", BUNDLE_FROZEN: "true" }.transform_keys(&:to_s)
  Bundler.with_original_env do
    sh(env, "bundle", "install", "--quiet")
    sh(env, "bundle", "exec", "archunit", "check", "--project", "lib", "--config", ".archunit.rb")
  end
end
