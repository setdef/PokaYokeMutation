# Packaging

The scripts in `packaging/` turn the orchestrator into the platform gems that a release of **Poka-Yoke Mutation** publishes. [ADR 0014](../decisions/0014-the-orchestrator-ships-as-a-fledge-app-inside-platform-gems.md) records why the orchestrator ships as a [Fledge](https://github.com/setdef/Fledge) app inside platform gems. Each script's header comment says what it does and how to run it.

## The pieces

Four parts work in this order, on a computer of each platform:

1. `packaging/build.rb` builds the app with the `fledge` command, which mise installs from Fledge's release, at the version in `packaging/mise.toml`. That Fledge is itself an app, with its Ruby and gems inside, so it needs no bundle here.
2. `packaging/app/` holds what the app adds to the gem's files: its program, `main.rb`, and a `Gemfile`, lockfile, and cached gems apart from the repository's. The orchestrator loads the Prism, ferro-kdl, and ferro-usage_lib that the app's lockfile lists, not those of the repository's `Gemfile.lock`.
3. `packaging/gem.rb` packs the app into the `pym` gem for the app's platform. The gem's executable, `exe/pym`, runs the launcher (`PokaYokeMutation::Launcher`), which starts the app with the user's words.
4. `packaging/check.rb` installs that gem and runs it as a user's shell would.

The `app` job of `.github/workflows/ci.yml` builds the app, packs the gem, and checks it on a runner of each platform that `pym` has a gem for, and the `gems` job gathers the five gems for the release. The `app` job starts once every test job of the run has passed.

## The oldest Linux

Each Linux gem runs on the oldest glibc that Fledge's default runtime runs on: 2.28 on x86_64, and 2.39 on ARM64. Fledge's opt-in runtime runs on glibc 2.28 on ARM64 too, but it contains code under the LGPL, and `pym` doesn't opt in to that license.

A gem's compiled file can need a newer glibc than the runtime does, and Fledge then only warns. So CI builds each app on a Linux with the gem's oldest glibc, and `build.rb` refuses an app that needs a newer one.

## The man page and the completion scripts

`packaging/gem.rb` copies every file that `pym.gemspec` lists into each platform gem, and the list holds `man/pym.1` and the scripts in `completions/`, which `rake docs:usage_files` writes from `pym.usage.kdl`. Two facts shape what the gem offers:

- **The scripts are shims.** A script that `usage generate completion` writes holds the whole spec and calls `usage complete-word` on each Tab, so a completion needs the `usage` command on the user's `PATH`. `pym` has no command that prints its spec or installs a script, because that would be a change to the command line, which the maintainer decides.
- **RubyGems doesn't install a man page or a completion script.** The files stay in the gem's folder, and [the install guide](../../how-to/install-pym.md#install-the-man-page-and-the-shell-completions) tells the user how to find and install them.

## Two Rubies

Whoever changes these files works with two Rubies at once, and a mistake about which one runs where fails only on a computer where the two differ:

- **The app's Ruby,** which Fledge takes from the runtime of its release, whatever Ruby runs `build.rb`. The orchestrator and its parse workers run on it.
- **The project's Ruby,** which the orchestrator finds on the `PATH` that the user started `pym` with. Every project process runs on it, so that the project's poka-yokes load the gems that the project installed for it ([The project's Ruby](loading-and-isolation.md#the-projects-ruby), [The project's `PATH`](loading-and-isolation.md#the-projects-path)).

The launcher runs on a third, the Ruby that installed the gem, which is the project's or another.

## The check

`packaging/check.rb` is the one place that runs the gem that a release publishes. It runs on Ruby 4.0, outside any bundle, and verifies three copies of the sample project: one with no Gemfile; one whose Gemfile lists `pym`, with `bundle exec`, because Bundler sets that up in the command's process before `pym` starts; and one whose Ruby isn't the one that installed the gem. It shapes each copy against two traps:

- **A verification whose project processes start on the app's Ruby passes** for a project that has no Gemfile, with the app's gems in place of the project's. So each copy gets a poka-yoke that passes only on the project's Ruby, and one that passes only when it finds that Ruby by name.
- **A project with few red rabbits never starts a parse worker,** which runs on the app's Ruby too. So each copy gets a file large enough that the instrumenter parses its plain red rabbits in a pool of workers.

Each copy's scope includes an ERB template, so the verification loads Herb, which the app has on every platform but Windows. On Windows the check runs `pym` on each copy twice: once to check that `pym` refuses the template with status 2, and once with the template out of scope.

A change that adds a gem to the app, or a process that runs on the app's Ruby, needs a step in the check that would fail without it.
