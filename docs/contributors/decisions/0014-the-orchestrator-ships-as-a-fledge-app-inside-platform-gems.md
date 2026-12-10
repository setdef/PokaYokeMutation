---
status: accepted
date: 2026-12-08
deciders: Not recorded.
---

# The orchestrator ships as a Fledge app inside platform gems

## Context and Problem Statement

The orchestrator is the program that each `pym` command runs. It reads the configuration, parses and instruments the project's files, and starts the project processes, which load the project's code and run its poka-yokes. It never loads the project's code, but it needs libraries, some of them with native extensions, such as a parser of its command line and a reader of its configuration file.

Users install Ruby tools with RubyGems, with `gem install` or a line in a project's Gemfile, and Bundler pins the version in the lockfile. Bundler adds a gem's runtime dependencies to the bundle's resolution before any of the gem's code runs. In a probe, Bundler couldn't add a gem that depended on `prism >= 1.7` to a bundle locked to Prism 1.6.0, and a gem that depended on `fiddle` built Fiddle at `bundle install`, which stopped on Linux where libffi's headers were missing and gave a Fiddle that failed to load on Windows.

[Fledge](https://github.com/setdef/Fledge) builds a Ruby program and the gems that its lockfile locks into an app that carries its own Ruby, and compiles each gem's native extension for that Ruby.

Where do the orchestrator's Ruby and libraries come from, and how do they reach a user who installs with RubyGems or Bundler, without entering the project's bundle?

## Decision Drivers

* A project can lock any version of the orchestrator's libraries, or none of them, and a Gemfile that lists `pym` still resolves.
* Installing `pym` builds nothing, least of all something that only Windows uses.
* The project's poka-yokes load the gem versions that the project locks, however `pym` was started.
* The project's code never runs beside a version of a library that the orchestrator needs.
* The project reuses before it builds: a Usage parser and a KDL reader that gems already provide are code to avoid writing.
* The orchestrator depends on gems with native extensions.
* `gem install` and a project's Gemfile both install `pym`, and Bundler pins its version in the lockfile.

No other driver was recorded.

## Considered Options

1. **A Fledge app inside platform gems.** The orchestrator ships as a Fledge app inside one platform gem for each platform Fledge builds for. The gem has no runtime dependency, and its executable, the launcher, starts the app with the user's words and the path and version of the Ruby that runs the launcher, and exits with the app's status. The orchestrator's libraries are ordinary gems in the app, and none of them enters a project's bundle. Project processes run the project's Ruby, which the launcher hands the app.
2. **A gem that depends on no gem,** carrying copies of the libraries it can copy, working around Bundler for the rest, and with a command-line parser and a configuration reader written in this repository.
3. **The libraries as runtime dependencies in the gemspec,** resolved in the project's bundle.
4. **The Usage parser's compiled extension carried in the gem,** one build for each platform and minor version of Ruby.
5. **The Usage parser's gem installed by the user,** loaded from outside the bundle.
6. **An orchestrator rewritten in Rust,** shipped as a binary.

## Decision Outcome

Chosen: option 1, because an app holds a Ruby and the gems that its lockfile locks, so the orchestrator can use gems freely, gems with native extensions among them, while none of them reaches a project's bundle, and users still install the platform gem with `gem install` or a Gemfile, with its version pinned in the lockfile. A download from a release page would lose RubyGems, Bundler, and the pinned version. The orchestrator never loads the project's code, so the project processes change only in the Ruby that runs them, which the launcher passes on.

Option 2 lost because the project reuses before it builds, and a parser and a format reader are among the examples that rule names, and because it keeps the copies and the workarounds that option 1 removes. Option 3 lost because a gem's runtime dependencies enter every bundle whose Gemfile lists the gem, and a dependency that a project's lockfile can't hold, or that Bundler compiles at `bundle install`, stops the project from adding `pym` at all, as the probes above showed. No reason was recorded for rejecting options 4, 5, and 6.

How the platform gems are built and checked is in [docs/contributors/design/packaging.md](../design/packaging.md), and how a project process finds the project's Ruby and bundle is in [docs/contributors/design/loading-and-isolation.md](../design/loading-and-isolation.md#two-kinds-of-process).

Confidence: the platform gems that the release built ran a verification on Linux, macOS, and Windows when installed with `gem install`, and probes showed the same through a project's Gemfile under `bundle exec`. CI's runs now show less: the `app` job builds and packs the gem for each of the seven platforms, and installs and runs it for the two x86_64 Linux platforms only, so nothing in CI runs the gems of the other five. The probes above are a recorded comparison that supports option 1 over option 3. No comparison with options 2, 4, 5, or 6 was recorded.

### Consequences

* Good, because Bundler resolves and builds nothing for `pym` in a project's bundle, whatever its lockfile holds.
* Good, because the orchestrator can depend on gems with native extensions, and on gems with dependencies of their own.
* Good, because the repository doesn't carry copies of other gems or work around Bundler.
* Bad, because each platform gem carries a Ruby and its gems, tens of megabytes.
* Bad, because only the platforms that Fledge builds for get a gem, and a release of Fledge can raise the oldest system that an app runs on.
* Bad, because each release of `pym` depends on releases of Fledge and of the gems the app locks, and the orchestrator runs on whatever Ruby Fledge's runtime carries.
* Bad, because the launcher costs a Ruby start with RubyGems, and a launcher that didn't start Ruby couldn't tell the app which Ruby ran the command.
* Bad, because on Windows the launcher has to keep the app from outliving it when the launcher is killed.
* Bad for maintainers, because the orchestrator runs on the app's Ruby and the project processes on the project's, so whatever the orchestrator takes from a Ruby's version has to come from the Ruby that the launcher names, and a project process started on the app's Ruby would run the poka-yokes against the app's gems without an error.
* Bad for maintainers, because every release needs a gem built and checked on a computer of each platform.

### Confirmation

The platform gem check that CI runs for the two x86_64 Linux platforms before a release. No test runs the gems of the other platforms.
