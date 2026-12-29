# Packaging

The scripts in `packaging/` turn the orchestrator into a [Fledge](https://github.com/setdef/Fledge) app, and have Fledge write the gems that a release of **Poka-Yoke Mutation** publishes. [ADR 0016](../decisions/0016-the-orchestrator-ships-as-a-fledge-app-in-gems-that-fledge-writes.md) records why the orchestrator ships as a Fledge app inside platform gems. Each script's header comment says what it does and how to run it.

## The pieces

Three parts work in this order, on a computer of each platform:

1. `packaging/app/` holds what the app adds to the files that `pym.gemspec` lists: its program, `main.rb`, its `fledge.kdl`, and a `Gemfile`, lockfile, and cached gems apart from the repository's. The orchestrator loads the Prism, ferro-kdl, and ferro-usage_lib that the app's lockfile lists, not those of the repository's `Gemfile.lock`.
2. `packaging/build.rb` builds the app with the `fledge` command, which mise installs from Fledge's release, at the version in `packaging/mise.toml`. That Fledge is itself an app, with its Ruby and gems inside, so it needs no bundle here. Because `fledge.kdl` asks for a gem with `packages`, Fledge writes the `pym` gem for the app's platform, whose command starts the app. It takes the gem's version, summary, author, licenses, and links from `pym.gemspec`, which describes `pym` here and is never built into a gem.
3. `packaging/check.rb` installs that gem and runs it as a user's shell would.

Each build also writes `pym-VERSION.gem`, for the computers that `pym` doesn't have a gem for. RubyGems and Bundler take it there, and its installation stops and says why. With it, a project's lockfile can list a platform that `pym` doesn't have a gem for. It is the same file from every platform's build, so one job alone gives it to the release.

The gem holds no library: its `lib` folder has only a file that says so. `pym` runs from the app's folder, `libexec`, so the project's code can't `require "pym"`, and Bundler adds nothing of `pym`'s to the project's load path.

The `app` job of `.github/workflows/ci.yml` builds the app and its gem, and checks the gem, on a runner of each platform that `pym` has a gem for, and the `gems` job gathers the gems for the release. After a release, the `rubygems` job pushes them to RubyGems.org with [Cutter](https://github.com/setdef/Cutter/blob/v3.2.0/docs/reference/rubygems.md). The `app` job starts once every test job of the run has passed.

## The oldest Linux

Each Linux gem runs on the oldest glibc that Fledge's default runtime runs on: 2.28 on x86_64, and 2.39 on ARM64. Fledge's opt-in runtime runs on glibc 2.28 on ARM64 too, but it contains code under the LGPL, and `pym` doesn't opt in to that license.

A gem's compiled file can need a newer glibc than the runtime does, and Fledge then only warns. So CI builds each app on a Linux with the gem's oldest glibc, and `build.rb` refuses an app that needs a newer one.

## The man page and the completion scripts

`packaging/build.rb` copies every file that `pym.gemspec` lists into the app's project, and the list holds `man/pym.1` and the scripts in `completions/`, which `rake docs:usage_files` writes from `pym.usage.kdl`. Two facts shape what the gem offers:

- **The scripts are shims.** A script that `usage generate completion` writes holds the whole spec and calls `usage complete-word` on each Tab, so a completion needs the `usage` command on the user's `PATH`. `pym` has no command that prints its spec or installs a script, because that would be a change to the command line, which the maintainer decides.
- **RubyGems doesn't install a man page or a completion script.** The files stay in the gem's folder, under `libexec/app`, and [the install guide](../../how-to/install-pym.md#install-the-man-page-and-the-shell-completions) tells the user how to find and install them.

## Two Rubies

Whoever changes these files works with two Rubies at once, and a mistake about which one runs where fails only on a computer where the two differ:

- **The app's Ruby,** which Fledge takes from the runtime of its release, whatever Ruby runs `build.rb`. The orchestrator and its parse workers run on it.
- **The project's Ruby,** which the orchestrator finds on the `PATH` that the user started `pym` with. Every project process runs on it, so that the project's poka-yokes load the gems that the project installed for it ([The project's Ruby](loading-and-isolation.md#the-projects-ruby), [The project's `PATH`](loading-and-isolation.md#the-projects-path)).

The gem's command runs on a third, the Ruby that installed the gem, which is the project's or another. On Linux and macOS the app replaces that Ruby's process. Windows can't replace a process, so there the command waits for the app.

## The check

`packaging/check.rb` is the one place that runs the gem that a release publishes. It runs outside any bundle, on a Ruby of the gem's platform, which `gem install` and the command need: Ruby 4.0, except on ARM64 Windows, where mise's Ruby 4.0 is for x64, so the tests' Ruby runs the check. It verifies four copies of the sample project: one with no Gemfile; one whose Gemfile lists `pym`, with `bundle exec`, because Bundler sets that up in the command's process before `pym` starts; one whose Ruby isn't the one that installed the gem; and one of that other Ruby inside `bundle exec` in another folder, whose Gemfile lists `pym`, with the `PATH` changed there, because Bundler keeps the `PATH` from before it. It shapes each copy against two traps:

- **A verification whose project processes start on the app's Ruby passes** for a project that has no Gemfile, with the app's gems in place of the project's. So each copy gets a poka-yoke that passes only on the project's Ruby, and one that passes only when it finds that Ruby by name.
- **A project with few red rabbits never starts a parse worker,** which runs on the app's Ruby too. So each copy gets a file large enough that the instrumenter parses its plain red rabbits in a pool of workers.

Each copy's scope includes an ERB template, so the verification loads Herb, which the app has on every platform but Windows. On Windows the check runs `pym` on each copy twice: once to check that `pym` refuses the template with status 2, and once with the template out of scope.

A change that adds a gem to the app, or a process that runs on the app's Ruby, needs a step in the check that would fail without it.
