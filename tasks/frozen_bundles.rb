# frozen_string_literal: true

require "open3"
require "rbconfig"

# How `rake bundle:frozen` checks the bundles that CI installs, other than the
# gate's own and the architecture task's, each with a lockfile beside its
# Gemfile: that a frozen `bundle install` would take the lockfile as it is.
#
# The check calls Bundler::Definition#ensure_equivalent_gemfile_and_lockfile,
# which Bundler doesn't document. Bundler::Installer calls it first in a
# frozen install, and it refuses a lockfile that lacks a gem the Gemfile
# names, or lists one it doesn't. It reads the two files and nothing else, so
# it runs in a fraction of a second on a computer that holds none of the
# bundle's gems and has no network, where an install of these bundles would
# download and compile gems, ferro-kdl and ferro-usage_lib among them. The
# method isn't a promise, so a test (test/tasks/frozen_bundles_test.rb) runs it
# against a Gemfile and a lockfile that disagree, and fails if a Bundler
# release changes what it does.
module FrozenBundles
  # The Gemfiles that CI installs with the lockfile beside them, from the
  # repository's root: the gate's, the tests on Prism 1.7.0, the one that
  # builds the app, and the app's.
  GEMFILES = %w[Gemfile gemfiles/prism_1_7.gemfile packaging/Gemfile packaging/app/Gemfile].freeze

  # Runs inside the Ruby that checks one bundle.
  SCRIPT = 'require "bundler"; Bundler.definition.ensure_equivalent_gemfile_and_lockfile'

  # The faults of +gemfile+, a path from +root+, as the text that Bundler gives
  # for them: empty when a frozen install would take the lockfile as it is.
  # The Ruby that checks starts outside this process's bundle, whose RUBYOPT
  # would set up the bundle of the gate instead. The environment goes to the
  # new process alone: Bundler.with_original_env swaps the environment of this
  # whole process while its block runs, and the tests that run beside this one
  # in other threads would start their processes in it.
  def self.fault(root, gemfile, capture = Open3.method(:capture2e))
    out, status = capture.call(environment(root, gemfile), RbConfig.ruby, "-e", SCRIPT)
    status.success? ? "" : "#{gemfile}: #{out}"
  end

  # The variables of a process that checks +gemfile+, a path from +root+:
  # those that this process had before Bundler changed them, and every other
  # variable of +current+ unset, which a spawn takes as nil.
  def self.environment(root, gemfile, current = ENV.to_h, original = Bundler.original_env)
    # String keys, which Ruby wants and RuboCop's Style/StringHashKeys forbids in a literal.
    own = { BUNDLE_GEMFILE: File.join(root, gemfile), BUNDLE_FROZEN: "true" }.transform_keys(&:to_s)
    unset = current.transform_values { nil }
    unset.merge(original, own)
  end

  # The faults of every bundle in GEMFILES, as a Hash of each Gemfile's path
  # to the text that Bundler gives for its fault, without the bundles that
  # have none.
  def self.faults(root)
    GEMFILES.to_h { |gemfile| [gemfile, fault(root, gemfile)] }
      .reject { |_, text| text.empty? }
  end

  public_constant(:GEMFILES)
  private_constant(:SCRIPT)
  private_class_method(:environment)
end
