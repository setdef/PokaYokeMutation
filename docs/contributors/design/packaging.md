# Packaging

The scripts in `packaging/` turn the orchestrator into the platform gems that a release of **Poka-Yoke Mutation** publishes. [ADR 0014](../decisions/0014-the-orchestrator-ships-as-a-fledge-app-inside-platform-gems.md) records why the orchestrator ships as a [Fledge](https://github.com/setdef/Fledge) app inside platform gems. Each script's header comment says what it does and how to run it.

## The pieces

Four parts work in this order, on a computer of each platform:

1. `packaging/build.rb` builds the app. It runs on the Ruby that runs Fledge ([Three Rubies](#three-rubies)), from the bundle of `packaging/Gemfile`, which holds Fledge and nothing that the app needs.
2. `packaging/app/` holds what the app adds to the gem's files: its program, `main.rb`, and a `Gemfile`, lockfile, and cached gems apart from the repository's. The orchestrator loads the Prism, ferro-kdl, and ferro-usage_lib that the app's lockfile lists, not those of the repository's `Gemfile.lock`.
3. `packaging/gem.rb` packs the app into the `pym` gem for the app's platform. The gem's executable, `exe/pym`, runs the launcher (`PokaYokeMutation::Launcher`), which starts the app with the path and version of the Ruby that runs the launcher.
4. `packaging/check.rb` installs that gem and runs it as a user's shell would.

The `app` job of `.github/workflows/gates.yml` runs on a runner of each platform that Fledge builds for, and its `gems` job gathers the five gems for the release. It runs the first three parts for every platform and the check only for `x86_64-linux`, so no job installs or runs the gem of another platform. It starts once every other job of the run has passed.

## The man page and the completion scripts

`packaging/gem.rb` copies every file that `pym.gemspec` lists into each platform gem, and the list holds `man/pym.1` and the scripts in `completions/`, which `rake docs:usage_files` writes from `pym.usage.kdl`. Two facts shape what the gem offers:

- **The scripts are shims.** A script that `usage generate completion` writes holds the whole spec and calls `usage complete-word` on each Tab, so a completion needs the `usage` command on the user's `PATH`. `pym` has no command that prints its spec or installs a script, because that would be a change to the command line, which the maintainer decides.
- **RubyGems doesn't install a man page or a completion script.** The files stay in the gem's folder, and [the install guide](../../how-to/install-pym.md#install-the-man-page-and-the-shell-completions) tells the user how to find and install them.

## Three Rubies

Whoever changes these files works with three Rubies at once, and a mistake about which one runs where fails only on a computer where two of them differ:

- **The Ruby that runs Fledge,** which `packaging/mise.toml` pins, and on Windows `mise.toml`, from Fledge's runtime itself. Fledge needs Ruby 4.1. `mise.toml` installs that runtime on every platform for the repository's tests, but in `packaging/` the Ruby of `packaging/mise.toml` comes first on the `PATH` on Linux and macOS (checked on macOS with `mise exec -- which -a ruby`).
- **The app's Ruby,** which Fledge takes from the runtime that it downloads, whatever Ruby runs Fledge. The orchestrator and its parse workers run on it.
- **The project's Ruby,** which runs the launcher, and whose path and version the launcher passes to the app in `PYM_PROJECT_RUBY` and `PYM_PROJECT_RUBY_VERSION`, with the `PATH` that the launcher started with in `PYM_PROJECT_SEARCH_PATH`. Every project process runs on it, so that the project's poka-yokes load the gems that the project installed for it ([The project's Ruby](loading-and-isolation.md#the-projects-ruby), [The project's `PATH`](loading-and-isolation.md#the-projects-path)).

## The check

`packaging/check.rb` is the one place that runs the gem that a release publishes. It runs on Ruby 4.0, outside any bundle, and shapes its copy of the sample project against two traps:

- **A verification whose project processes start on the app's Ruby passes** for a project that has no Gemfile, with the app's gems in place of the project's. So the copy gets a poka-yoke that passes only on the Ruby that runs the check.
- **A project with few red rabbits never starts a parse worker,** which runs on the app's Ruby too. So the copy gets a file large enough that the instrumenter parses its plain red rabbits in a pool of workers.

The copy's scope includes an ERB template, so the run loads Herb, which the app has on every platform but Windows. On Windows the check runs `pym` on the copy twice: once to check that `pym` refuses the template with status 2, and once with the template out of scope.

A change that adds a gem to the app, or a process that runs on the app's Ruby, needs a step in the check that would fail without it.
