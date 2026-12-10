# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name = "pym"
  # Bundler evaluates this file before the tests start SimpleCov, so it reads
  # the version as text. Requiring lib/pym/version would run its lines
  # before coverage measures them.
  spec.version = File.read(File.expand_path("lib/pym/version.rb", __dir__))[/VERSION = "([^"]+)"/, 1]
  spec.authors = ["setdef"]
  spec.summary = "Error-proofing verification of your Ruby poka-yokes."
  spec.description = "Poka-Yoke Mutation verifies your poka-yokes, your Minitest or RSpec tests. A red rabbit is " \
    "your code with one known defect: Poka-Yoke Mutation makes red rabbits, runs each one through your " \
    "poka-yokes, and reports each one that your poka-yokes missed. It writes its log in the JSON schema that " \
    "Stryker Mutator's tools share."
  spec.homepage = "https://github.com/setdef/PokaYokeMutation"
  spec.licenses = ["Apache-2.0", "0BSD", "BSD-3-Clause", "MIT"]

  # Ruby 3.3 and 3.4 are unsupported, and nothing blocks them: loading the
  # runtime on one prints a notice that links to
  # docs/reference/supported-rubies-and-systems.md. A floor of 4.0 here would
  # make Bundler and RubyGems refuse the gem there.
  spec.required_ruby_version = ">= 3.3"

  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["bug_tracker_uri"] = "https://forum.setdef.com/c/pym/16"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/trunk/CHANGELOG.md"

  spec.files = Dir[
    "exe/*",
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
  spec.bindir = "exe"
  spec.executables = ["pym"]
  spec.require_paths = ["lib"]

  # No runtime dependency, so that a bundle that holds the gem resolves and
  # builds nothing for it. The executable is the launcher of the Fledge app
  # that packaging/gem.rb packs into the platform gem, which holds the
  # orchestrator's Ruby and gems (docs/contributors/decisions/0011).
end
