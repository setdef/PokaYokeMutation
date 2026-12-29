# frozen_string_literal: true

require "rbconfig"

namespace :test do
  desc "Run the tests with the projects on the Ruby that the tests run on, in place of the Ruby that " \
    "PYM_PROJECT_RUBY names"
  task :projects_on_tests_ruby do
    # Rake again, in a process of its own, with both variables naming this
    # Ruby, on which pym then starts the projects' processes (see
    # SharedKernel::Verification::Project::Ruby). An environment hash with
    # string keys, which RuboCop's Style/StringHashKeys forbids in a literal.
    named = { PYM_PROJECT_RUBY: RbConfig.ruby, PYM_PROJECT_RUBY_VERSION: RUBY_VERSION }.transform_keys(&:to_s)
    sh(named, RbConfig.ruby, Gem.bin_path("rake", "rake"), "test:core")
  end
end
