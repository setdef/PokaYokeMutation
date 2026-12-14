# Packaging

The scripts in `packaging/` turn the orchestrator into the platform gems that a release of **Poka-Yoke Mutation** publishes. [ADR 0014](../decisions/0014-the-orchestrator-ships-as-a-fledge-app-inside-platform-gems.md) records why the orchestrator ships as a [Fledge](https://github.com/setdef/Fledge) app inside platform gems. Each script's header comment says what it does and how to run it.

## The pieces

Four parts work in this order, on a computer of each platform:

1. `packaging/build.rb` builds the app. It runs on the Ruby that runs Fledge ([Three Rubies](#three-rubies)), from the bundle of `packaging/Gemfile`, which holds Fledge and nothing that the app needs.
2. `packaging/app/` holds what the app adds to the gem's files: its program, `main.rb`, and a `Gemfile`, lockfile, and cached gems apart from the repository's. The orchestrator loads the Prism, ferro-kdl, and ferro-usage_lib that the app's lockfile lists, not those of the repository's `Gemfile.lock`.
3. `packaging/gem.rb` packs the app into the `pym` gem for the app's platform. The gem's executable, `exe/pym`, runs the launcher (`PokaYokeMutation::Launcher`), which starts the app with the path and version of the Ruby that runs the launcher.
4. `packaging/check.rb` installs that gem and runs it as a user's shell would.

The `app` job of `.github/workflows/gates.yml` runs on a runner of each platform that Fledge builds for, and its `gems` job gathers the five gems for the release. It runs the first three parts for every platform and the check only for `x86_64-linux`, so no job installs or runs the gem of another platform. It starts once every other job of the run has passed.

## The Linux builds

A compiled file needs the glibc it was compiled against or a newer one, and Fledge compiles the app's gems on the computer that builds the app, so a Linux gem runs on the oldest glibc of the computer that built it. Fledge gives each platform's default runtime a floor, the oldest glibc that its apps run on (`Fledge::Platform#linux_floor`), and `packaging/build.rb` reads it from Fledge and refuses an app whose `fledge.cfg` says it needs a newer one, because Fledge only warns.

- **`x86_64-linux`** has a floor of glibc 2.28, so its `app` job runs in PyPA's manylinux_2_28 image, whose glibc is 2.28, at the digest that Fledge's `runtime/sources.yml` pins. The job runs `check.rb` there too, so the gem is installed and run on the floor.
- **`aarch64-linux`** has a floor of glibc 2.39, which Ubuntu 24.04 has, so its `app` job builds on GitHub's `ubuntu-24.04-arm` runner with no container. Fledge's opt-in runtime for ARM64 would keep the floor at 2.28, but it holds code under the LGPL, and pym's gems don't opt in to additional license obligations.

When Fledge raises or lowers a floor, the image or runner of that platform moves with it.

## The man page and the completion scripts

`packaging/gem.rb` copies every file that `pym.gemspec` lists into each platform gem, and the list holds `man/pym.1` and the scripts in `completions/`, which `rake docs:usage_files` writes from `pym.usage.kdl`. Two facts shape what the gem offers:

- **The scripts are shims.** A script that `usage generate completion` writes holds the whole spec and calls `usage complete-word` on each Tab, so a completion needs the `usage` command on the user's `PATH`. `pym` has no command that prints its spec or installs a script, because that would be a change to the command line, which the maintainer decides.
- **RubyGems doesn't install a man page or a completion script.** The files stay in the gem's folder, and [the install guide](../../how-to/install-pym.md#install-the-man-page-and-the-shell-completions) tells the user how to find and install them.

## Three Rubies

Whoever changes these files works with three Rubies at once, and a mistake about which one runs where fails only on a computer where two of them differ:

- **The Ruby that runs Fledge,** which `mise.toml` pins, as the Ruby that the repository's tests run on: Outfit's default build of Ruby 4.1.0-preview2, from the release of outfit-rb/builds that Fledge's `runtime/sources.yml` pins. Fledge needs Ruby 4.1.
- **The app's Ruby,** which Fledge takes from the runtime that it downloads, whatever Ruby runs Fledge. The orchestrator and its parse workers run on it. Each release of Fledge pins the Outfit release that its runtimes carry, so `mise.toml` moves to that release when `packaging/Gemfile` moves to the Fledge release, and the tests, Fledge, and the app stay on one build.
- **The project's Ruby,** which runs the launcher, and whose path and version the launcher passes to the app in `PYM_PROJECT_RUBY` and `PYM_PROJECT_RUBY_VERSION`. Every project process runs on it, so that the project's poka-yokes load the gems that the project installed for it ([The project's Ruby](loading-and-isolation.md#the-projects-ruby)).

## The check

`packaging/check.rb` is the one place that runs the gem that a release publishes. It runs on Ruby 4.0, outside any bundle, and shapes its copy of the sample project against two traps:

- **A verification whose project processes start on the app's Ruby passes** for a project that has no Gemfile, with the app's gems in place of the project's. So the copy gets a poka-yoke that passes only on the Ruby that runs the check.
- **A project with few red rabbits never starts a parse worker,** which runs on the app's Ruby too. So the copy gets a file large enough that the instrumenter parses its plain red rabbits in a pool of workers.

A change that adds a gem to the app, or a process that runs on the app's Ruby, needs a step in the check that would fail without it.
