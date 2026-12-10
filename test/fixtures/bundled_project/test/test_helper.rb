# frozen_string_literal: true

require "doubler"
require "minitest/autorun"

# Records, for the test that started the run, the Gemfile that this process
# runs under, whether it set up Bundler, and the BUNDLE_FROZEN that it
# inherited from `pym verify`.
seen = [
  ENV.fetch("BUNDLE_GEMFILE", ""),
  defined?(Bundler::SharedHelpers) ? "bundled" : "unbundled",
  ENV.fetch("BUNDLE_FROZEN", ""),
]
File.write("bundle-seen", seen.join("\n"))
