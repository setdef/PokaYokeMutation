# Contributor documentation

These pages are for the people and agents who change **Poka-Yoke Mutation**. The documentation for people who use `pym` starts at [the user documentation](../README.md).

- [Working rules](../../CONTRIBUTING.md): the rules for every change, covering the trunk, commit messages, tests, documentation, security, and licenses. Read it before your first commit.
- [Design](design/README.md): how each part of the code works, why it is shaped that way, and its traps. Start here to change the code.
- [Decisions](decisions/README.md): the architecture decisions that the structure rests on, each with the options weighed.
- [Contributor glossary](glossary.md): the terms that the code and the design pages use beyond the user documentation's.
- [Voice](voice.md): the wording rules for what `pym` prints and what its documentation says. Read it before you write output or documentation.

## Setting up

Install [mise](https://mise.jdx.dev), and run `mise x -- bash bin/setup` in the repository's folder, on Linux, macOS, or Windows, where Git for Windows provides `bash`. Run every other command of the repository as `mise x -- <command>` too, so that it uses the tools that `mise.toml` pins; the comments in `mise.toml` and `bin/setup` say what each installs and why. Run `bin/setup` in the clone itself, never in a Git worktree, because it installs a pre-commit hook that every worktree of the clone shares.

On Linux, the tests need glibc 2.34 or newer on x86_64, for the precompiled sqlite3 and nokogiri gems that the bundle installs, and glibc 2.38 or newer on ARM64, for the Ruby that the tests run on.

## Before a push

`bundle exec rake` runs every check of the gate. `bundle exec rake -T gate` describes `gate:impact`, which runs only the checks that a change can reach from a commit whose tree passed the gate, and refuses, with `narrow`, a change that needs the whole gate. `bundle exec rake docs:links` checks the relative links in Markdown, and `bundle exec rake` runs it.

Turn on the pre-push hook with `cp .githooks/pre-push "$(git rev-parse --git-path hooks)/pre-push"`. The hook runs `rake "gate:impact[GREEN]"` before each push, where GREEN is the commit that the push replaces. Don't set `core.hooksPath` instead. `pre-commit install` refuses to run while it is set, and Git ignores `.git/hooks`, where pre-commit keeps its hook, until you unset it.

## Continuous integration

The workflows are in `.github/workflows/`, and each one's header comment describes it.
