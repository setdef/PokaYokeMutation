# frozen_string_literal: true

# What pym is, for the Fledge app that packaging/build.rb builds, whose gem
# takes its version, summary, author, licenses, and links from here, and for the
# repository's bundle. The gem that people install holds that app, and not these
# files as a library, so it doesn't have an executable or a dependency here.
Gem::Specification.new do |spec|
  spec.name = "pym"
  # Bundler evaluates this file before the tests start SimpleCov, so it reads
  # the version as text. Requiring lib/pym/version would run its lines
  # before coverage measures them.
  spec.version = File.read(File.expand_path("lib/pym/version.rb", __dir__))[/VERSION = "([^"]+)"/, 1]
  spec.authors = ["setdef"]
  spec.summary = "Error-proofing verification of your Ruby poka-yokes."
  spec.homepage = "https://github.com/setdef/PokaYokeMutation"
  spec.licenses = ["Apache-2.0", "0BSD", "BSD-3-Clause", "MIT"]

  # The oldest Ruby that the project process's code is written for. Ruby 3.3 and
  # 3.4 are unsupported, and nothing blocks them: loading the runtime on one
  # prints a notice that links to
  # docs/reference/supported-rubies-and-systems.md.
  spec.required_ruby_version = ">= 3.3"

  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["bug_tracker_uri"] = "https://forum.setdef.com/c/pym/16"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/trunk/CHANGELOG.md"

  spec.files = Dir[
    "lib/**/*.rb",
    "lib/**/*.js",
    "lib/**/*.sh",
    "sig/**/*.rbs",
    # The Usage spec of the command line, which pym's Fledge app reads its
    # words with (lib/pym/orchestrator/cli/usage/command_flags.rb).
    "pym.usage.kdl",
    # The man page and the shell completion scripts that rake docs:usage_files
    # writes from that spec, for a user to install where the system looks for
    # them.
    "man/*",
    "completions/*",
    "README.md",
    "CHANGELOG.md",
    "LICENSE",
    "LICENSES/*"
  ]
  spec.require_paths = ["lib"]
end
