# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in pym.gemspec
gemspec

# Opens a console.
gem "irb", "~> 1.18"
# Runs the tests.
gem "minitest", "~> 6.0"
# Schedules the bound on each test, which stops while a test waits for a run
# that other tests share. Timeout can't stop a bound, and a thread that the
# tests start is one that RuboCop's ThreadSafety/NewThread refuses. Rails
# depends on it, so the bundle has it already.
gem "concurrent-ruby", "~> 1.3"
# Validates the tests' reports against the report schema.
gem "json_schemer", "~> 2.5"
# Stubs objects in the tests.
gem "minitest-mock", "~> 5.27"
# Adds hooks that run around a whole test class, which the Minitest adapter's
# tests run, in processes of their own.
gem "minitest-hooks", "~> 1.5", require: false
# Runs a failing test again, which the Minitest adapter's tests check adds to
# the test's bucket, in processes of their own.
gem "minitest-retry", "~> 0.3", require: false
# Runs the specs that the RSpec adapter's tests load, in this process and in
# processes of their own. The gem doesn't depend on it: a project's bundle
# chooses its RSpec.
gem "rspec-core", "~> 3.13", require: false
# Runs a failing example again, which the RSpec adapter's tests check adds to
# the example's bucket, in processes of their own.
gem "rspec-retry", "~> 0.6", require: false
# Runs the tasks.
gem "rake", "~> 13.0"
# Measures test coverage, and fails below 100% of lines and branches.
gem "simplecov", "~> 1.3"
# Prepends a load_iseq of its own, which the loader's tests check the hook
# stays ahead of, in processes of their own. The runtime never loads it.
gem "bootsnap", "~> 1.26", require: false
# Autoloads the project that the loader's tests check comes through the hook,
# in processes of their own. The runtime never loads it.
gem "zeitwerk", "~> 2.8", require: false
# Writes a red rabbit that spans several lines on one line, in the
# orchestrator, which loads it from pym's Fledge app (packaging/app/Gemfile)
# at the version that the app locks, so the gem doesn't depend on it. It
# loads its files with zeitwerk, above.
gem "refract", "2.0.0", require: false
# Reads the regular expressions that pym simulates errors in, in the
# orchestrator, as refract above.
gem "regexp_parser", "2.14.0", require: false
# Runs the Rails app that the Minitest adapter's tests write, in processes of
# their own, to check a test that forks as Rails' isolated tests do. The
# runtime never loads it.
gem "railties", "~> 8.1", require: false
# Runs the models and the transactional fixtures of the Rails app that the
# RSpec adapter's end-to-end tests write. The runtime never loads it.
gem "activerecord", "~> 8.1", require: false
# Gives that app a database in a file, with no server to reach. The runtime
# never loads it.
gem "sqlite3", "~> 2.10", require: false
# Runs the specs of that app, which use rspec-rails as a Rails app's specs do,
# in processes of their own. The runtime never loads it.
gem "rspec-rails", "~> 8.1", require: false
# Ruby's win32-registry, a default gem on Windows, depends on fiddle, so a
# Ruby process on Windows whose GEM_PATH is a bundle's BUNDLE_PATH alone, as
# Bundler sets it for the processes it starts, stops at start without a
# fiddle there. The suite loads Ruby's own Fiddle (test/test_helper.rb), and
# Linux and macOS install none, so no build happens there.
gem "fiddle", "~> 1.1", platforms: :windows, require: false
# Renders the templates that the template hooks' tests check get their
# instrumented text through Tilt, in processes of their own. The runtime
# never loads it.
gem "tilt", "~> 2.10", require: false
# Gives Active Support the time zone data that Windows lacks, which the Rails
# app of the tests needs there. A new Rails app's Gemfile lists it for Windows.
gem "tzinfo-data", "~> 1.2", require: false

# The gems of setdef/Ferro that the orchestrator reads KDL and its command line
# with, inside pym's Fledge app (docs/contributors/decisions/0016), so the gem
# doesn't depend on them. Only the tests' Ruby needs them, and not the Ruby 4.0
# that the projects that the tests verify run on.
tests_ruby = %w[mri_41 windows_41]
# Reads KDL 2. Bundler installs it from vendor/cache, which holds the gem of
# Ferro's release for the `ruby` platform, and compiles its Rust extension with
# the Rust that mise.toml pins: Bundler can't install the one version that
# RubyGems.org has, 0.7.0, because RubyGems.org's index lacks three of its
# dependencies (setdef/PokaYokeMutation#161).
gem "ferro-kdl", "0.3.0", platforms: tests_ruby, require: false, force_ruby_platform: true
# Reads a command line from a Usage spec, at the version that the app locks.
gem "ferro-usage_lib", "0.13.0", platforms: tests_ruby, require: false
# Compiles the Rust extension of ferro-kdl.
# Bundler doesn't fetch the metadata of a dependency of a gem that only
# vendor/cache holds, so without this line `bundle lock --update` can't find
# rb_sys.
gem "rb_sys", "~> 0.9.129", platforms: tests_ruby, require: false
# Finds the tags of ERB templates, in the orchestrator, which loads it from
# pym's Fledge app at the version that the app locks, as refract above.
# Herb has no gem for Windows, and its source gem doesn't install there
# (setdef/PokaYokeMutation#165), so only the tests' Ruby on Linux and macOS
# installs it, and the tests that need it run everywhere but Windows.
gem "herb", "0.12.0", platforms: "mri_41", require: false

# Lints the code and the Ruby in Markdown, with the plugins below.
gem "rubocop", "~> 1.21"
# Lints the Ruby code blocks in Markdown files.
gem "rubocop-md", "~> 3.0"
# Reads the Markdown files whose links tasks/doc_links.rb checks. rubocop-md
# depends on it too.
gem "kramdown", "~> 2.6"
# Lints the tests.
gem "rubocop-minitest", "~> 0.41"
# Lints the RBS files.
gem "rubocop-on-rbs", "~> 2.2"
# Lints the gemspec for packaging mistakes.
gem "rubocop-packaging", "~> 0.6"
# Flags code that can run faster.
gem "rubocop-performance", "~> 1.27"
# Lints the Rake tasks.
gem "rubocop-rake", "~> 0.7"
# Flags code that is unsafe across threads.
gem "rubocop-thread_safety", "~> 0.8"

# Suggests where documentation is missing or weak.
gem "inch", "~> 0.4"
# Scores each file's complexity, in RubyCritic.
gem "flog", "~> 4.8"
# Pinned as in ruby_quality's Gemfile template.
gem "ostruct", "~> 0.6.3"
# Generates the RDoc documentation and checks its coverage.
gem "rdoc", "~> 8.0"
# Rates the code's quality.
gem "rubycritic", "~> 5.0"
# Checks the RBS types against the code.
gem "steep", "~> 2.1"
