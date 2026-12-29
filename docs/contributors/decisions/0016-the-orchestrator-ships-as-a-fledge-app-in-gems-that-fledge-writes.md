---
status: accepted
date: 2026-12-29
deciders: The maintainer decided that `pym` is published to RubyGems.org as a gem of its Fledge app ([#188](https://github.com/setdef/PokaYokeMutation/issues/188)). The architect chose the options below within that decision. Who chose the Fledge app in the first place wasn't recorded.
---

# The orchestrator ships as a Fledge app, in gems that Fledge writes

## Context and Problem Statement

The orchestrator is the program that each `pym` command runs. It reads the configuration, parses and instruments the project's files, and starts the project processes, which load the project's code and run its poka-yokes. It never loads the project's code, but it needs libraries, some of them with native extensions, such as a parser of its command line and a reader of its configuration file.

Users install Ruby tools with RubyGems, with `gem install` or a line in a project's Gemfile, and Bundler pins the version in the lockfile. Bundler adds a gem's runtime dependencies to the bundle's resolution before any of the gem's code runs. In a probe, Bundler couldn't add a gem that depended on `prism >= 1.7` to a bundle locked to Prism 1.6.0, and a gem that depended on `fiddle` built Fiddle at `bundle install`, which stopped on Linux where libffi's headers were missing and gave a Fiddle that failed to load on Windows.

[Fledge](https://github.com/setdef/Fledge) builds a Ruby program and the gems that its lockfile locks into an app that carries its own Ruby. It can also write a gem for each platform that holds the app and a command that starts it.

The project processes have to run on the project's Ruby, for which the project installed its gems, and not on the app's. RubyGems starts a gem's command on the Ruby that installed the gem, which isn't the project's when someone installs `pym` once for several projects.

Where do the orchestrator's Ruby and libraries come from, how do they reach a user who installs with RubyGems or Bundler without entering the project's bundle, and how does the orchestrator find the project's Ruby?

## Decision Drivers

* A project can lock any version of the orchestrator's libraries, or none of them, and a Gemfile that lists `pym` still resolves.
* Installing `pym` builds nothing, least of all something that only Windows uses.
* The project's poka-yokes load the gem versions that the project locks, however `pym` was started.
* The project's code never runs beside a version of a library that the orchestrator needs.
* The project reuses before it builds: a Usage parser, a KDL reader, and a gem of an app are code to avoid writing.
* The orchestrator depends on gems with native extensions.
* `gem install` and a project's Gemfile both install `pym`, and Bundler pins its version in the lockfile.
* RubyGems doesn't install a gem of `pym` that can't run on the computer (#188).

## Considered Options

1. **A Fledge app in gems that Fledge writes, and an orchestrator that finds the project's Ruby.** Fledge writes one gem for each platform that `pym` supports, with no runtime dependency, and one for every other computer, whose installation stops and says why. Each gem's command starts the app with the user's words and nothing else. The orchestrator starts `ruby` by name in the project's root, with the user's `PATH`, and asks it for its path and version.
2. **A Fledge app in gems that this repository packs, with a launcher of `pym`'s as the command.** The launcher hands the app the path and version of the Ruby that runs it, and the `PATH`.
3. **A gem that depends on no gem,** carrying copies of the libraries it can copy, working around Bundler for the rest, and with a command-line parser and a configuration reader written in this repository.
4. **The libraries as runtime dependencies in the gemspec,** resolved in the project's bundle.
5. **The Usage parser's compiled extension carried in the gem,** one build for each platform and minor version of Ruby.
6. **The Usage parser's gem installed by the user,** loaded from outside the bundle.
7. **An orchestrator rewritten in Rust,** shipped as a binary.

## Decision Outcome

Chosen: option 1. An app holds a Ruby and the gems that its lockfile locks, so the orchestrator can use gems freely, gems with native extensions among them, while none of them reaches a project's bundle. The first `ruby` on the user's `PATH` is the one that their shell runs in the project, and starting it lets a version manager choose it as it does there.

Option 2 lost because the Ruby that runs the gem's command is the one that installed `pym`, so one installed `pym` ran every project on that Ruby, and because Fledge writes the same gems, with the platform names and the gem for other computers that this repository would have had to add. Option 3 lost because the project reuses before it builds, and a parser and a format reader are among that rule's examples, and because it keeps copies and workarounds that an app doesn't need. Option 4 lost because a gem's runtime dependencies enter every bundle whose Gemfile lists the gem, and a dependency that a project's lockfile can't hold, or that Bundler compiles at `bundle install`, stops the project from adding `pym` at all, as the probes above showed. No reason was recorded for rejecting options 5, 6, and 7.

How the gems are built and checked is in [docs/contributors/design/packaging.md](../design/packaging.md), and how the orchestrator finds the project's Ruby and `PATH` is in [docs/contributors/design/loading-and-isolation.md](../design/loading-and-isolation.md#the-projects-ruby).

Confidence: the check of the gem passed on x86_64 Linux and on x64 Windows. It installs the gem that Fledge wrote and verifies three projects: one without a Gemfile, one that lists `pym` in its Gemfile, and one whose Ruby isn't the one that installed `pym`. The probes above are a recorded comparison that supports option 1 over option 4. No comparison with options 3, 5, 6, or 7 was recorded.

### Consequences

* Good, because Bundler resolves and builds nothing for `pym` in a project's bundle, whatever its lockfile holds.
* Good, because the orchestrator can depend on gems with native extensions, and on gems with dependencies of their own.
* Good, because one installed `pym` serves projects on different Rubies.
* Good, because the repository doesn't carry copies of other gems, code that packs a gem, or a launcher.
* Bad, because each platform gem carries a Ruby and its gems, tens of megabytes.
* Bad, because only the platforms that Fledge builds for can have a gem, and a release of Fledge can raise the oldest system that an app runs on, as it did for ARM64 Linux.
* Bad, because each release of `pym` depends on releases of Fledge and of the gems the app locks, and the orchestrator runs on whatever Ruby Fledge's runtime carries.
* Bad, because where the user's `PATH` lacks the project's Ruby, as in an editor started outside the user's shell, `pym` stops or runs the poka-yokes on another Ruby.
* Bad, because on Windows, where the command's Ruby waits for the app, killing that Ruby leaves the verification running to its end.
* Bad, because nobody can `require` a library of `pym`'s.
* Bad for maintainers, because the orchestrator runs on the app's Ruby and the project processes on the project's, and a project process started on the app's Ruby would run the poka-yokes against the app's gems without an error.
* Bad for maintainers, because the orchestrator relies on Fledge's launcher putting the app's folder first on the `PATH`, and on nothing else of the launcher's changing it.
* Bad for maintainers, because every release needs a gem built and checked on a computer of each platform.

### Confirmation

The `app` job of `.github/workflows/ci.yml`, which every release waits for, runs `packaging/check.rb` on each platform that `pym` has a gem for. In each project that it verifies, one poka-yoke passes only on the project's Ruby, and another only when it finds that Ruby by name.

## More Information

This record replaces [ADR 0014](https://github.com/setdef/PokaYokeMutation/blob/8e83dcf132de38df6b78f261205b9612401a7c13/docs/contributors/decisions/0014-the-orchestrator-ships-as-a-fledge-app-inside-platform-gems.md), which chose option 2.
