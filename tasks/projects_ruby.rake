# frozen_string_literal: true

require "rbconfig"

namespace :test do
  desc "Run the tests with the projects on the Ruby that the tests run on, Ruby's master, in place of the Ruby " \
    "that PYM_PROJECT_RUBY names"
  task :projects_on_master do
    # Rake again, in a process of its own, with neither variable set, so that
    # pym starts the projects' processes on its own Ruby (see SharedKernel::Verification::Project::Ruby),
    # and bundle:projects installs nothing. An environment hash with string
    # keys, which RuboCop's Style/StringHashKeys forbids in a literal; nil
    # unsets a variable.
    unset = { PYM_PROJECT_RUBY: nil, PYM_PROJECT_RUBY_VERSION: nil }.transform_keys(&:to_s)
    sh(unset, RbConfig.ruby, Gem.bin_path("rake", "rake"), "test:core")
  end
end
