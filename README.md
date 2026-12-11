# Poka-Yoke Mutation

[![CI](https://github.com/setdef/PokaYokeMutation/actions/workflows/ci.yml/badge.svg?branch=trunk)](https://github.com/setdef/PokaYokeMutation/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/setdef/PokaYokeMutation)](https://github.com/setdef/PokaYokeMutation/releases/latest)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)
[![Forum: Discussion](https://img.shields.io/badge/forum-discussion-5865F2.svg?logo=discourse)](https://forum.setdef.com/tags/c/pym/16/discussion) [![Forum: Bug Reports](https://img.shields.io/badge/forum-bug_reports-4954d5.svg?logo=discourse)](https://forum.setdef.com/tags/c/pym/16/bug) [![Forum: Announcements](https://img.shields.io/badge/forum-announcements-3b44ac.svg?logo=discourse)](https://forum.setdef.com/tags/c/pym/16/announcement)

![Pym, the red rabbit, feeds a punched paper tape into a machine of gears and gauges, whose arms sort green balls into a basket and red balls into a crate.](docs/images/sorting-machine.webp)

Find the defects that your Ruby tests let through.

**Poka-Yoke Mutation** verifies your [poka-yokes](docs/reference/glossary.md#poka-yoke), your Minitest or RSpec tests. Its command, `pym`, puts one known defect at a time into your code, runs your poka-yokes with each defect in place, and reports each defect that none of them failed on. From that report you learn which poka-yoke to strengthen, which code no poka-yoke runs, and which code nothing needs.

It's for Ruby developers whose poka-yokes pass and who want to know what those poka-yokes would let through, whether a person or an agent wrote the code. It runs on Linux, macOS, and Windows, for plain Ruby projects and Rails apps.

Code coverage, as [SimpleCov](https://github.com/simplecov-ruby/simplecov) measures it, shows which lines your poka-yokes run. `pym` finds which defects in those lines your poka-yokes would accept, and counts each defect in a line that no poka-yoke runs as a miss too. If you know mutation testing, Poka-Yoke Mutation uses the same method, in the words of Lean manufacturing. If you have used a Stryker Mutator tool, [Poka-Yoke Mutation for those coming from Stryker Mutator](docs/reference/coming-from-stryker-mutator.md) pairs each term, status, option, and file you know with its counterpart here. `pym` writes its JSON log in the schema that Stryker Mutator's tools share, sends it to the Stryker Dashboard, and serves Stryker Mutator's extension for Visual Studio Code.

## Terms

Poka-Yoke Mutation takes its words from error-proofing in factories, where a poka-yoke is a device that detects a defect, and the [Glossary](docs/reference/glossary.md) defines each one. These are enough to read its output:

- A [red rabbit](docs/reference/glossary.md#red-rabbit) is your code with one known [defect](docs/reference/glossary.md#defect), such as a `>=` changed to `>`. `pym` runs each red rabbit through your poka-yokes. A poka-yoke that fails [rejects](docs/reference/glossary.md#rejected) it.
- A [miss](docs/reference/glossary.md#miss) is a red rabbit that no poka-yoke rejected: one [falsely accepted](docs/reference/glossary.md#falselyaccepted), when the poka-yokes that run the changed code all passed, or one with [no controls](docs/reference/glossary.md#nocontrols), when no poka-yoke runs that code.
- The [miss rate](docs/reference/glossary.md#miss-rate) is the share of the red rabbits that your poka-yokes missed. Lower is better.

## An example

Acme's shop is a Ruby library with one class, `Invoice`, in 44 lines, and three Minitest poka-yokes, which pass. It's in [`docs/examples/shop/first/`](docs/examples/shop/first/). In the shop's folder, with `pym` installed and the shop's bundle installed, `pym verify` verifies the poka-yokes and prints its log:

```console
$ pym verify
In the green rabbit test, 3 poka-yokes accepted your unchanged code in 0 seconds: 0 ms inside the poka-yokes and 0 ms outside them, which pym adds to each red rabbit's time limit.

All poka-yokes/invoice_test.rb
  ✓ test_no_discount_below_the_threshold (rejected 11)
  ✓ test_subtotal_adds_each_price_times_its_quantity (rejected 1)
  ✓ test_ten_percent_off_from_the_threshold (rejected 5)

[NoControls] BlockStatement
lib/invoice.rb:41:5
-       today > @due_on
+       nil

[NoControls] ConditionalExpression
lib/invoice.rb:41:5
-       today > @due_on
+       true

[NoControls] ConditionalExpression
lib/invoice.rb:41:5
-       today > @due_on
+       false

[FalselyAccepted] EqualityOperator
lib/invoice.rb:31:6
-       (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
+       (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
Controls:
    test_no_discount_below_the_threshold
    test_ten_percent_off_from_the_threshold


[NoControls] EqualityOperator
lib/invoice.rb:41:5
-       today > @due_on
+       today >= @due_on

[NoControls] EqualityOperator
lib/invoice.rb:41:5
-       today > @due_on
+       today <= @due_on

Ran 0.96 poka-yokes per red rabbit on average.
------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
            |        % Miss rate |            |           |                    |               |                |                |
File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files   | 26.09 |       5.56 |         17 |         0 |                  1 |             5 |              0 |              0 |
 invoice.rb | 26.09 |       5.56 |         17 |         0 |                  1 |             5 |              0 |              0 |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 26.09%, in the yellow zone.
```

The times in the first line differ from run to run. At a terminal, `pym` also writes in color and draws a progress bar.

First, in the [green rabbit test](docs/reference/glossary.md#green-rabbit-test), `pym` ran the poka-yokes on the unchanged code, and all three passed. Then it made 23 red rabbits. The poka-yokes rejected 17 of them and missed 6:

- **One red rabbit falsely accepted.** With the discount starting above $100 instead of at $100, both poka-yokes that run that line still pass, because neither tests a subtotal of exactly $100. The countermeasure is to strengthen one of them with that case.
- **Five red rabbits with no controls.** No poka-yoke calls `overdue?`, so any change to line 41 goes unnoticed. The countermeasure is to implement a poka-yoke for it, or delete the method if nothing needs it.

`pym` also wrote the same log as a web page, `reports/mutation/mutation.html`, where you can find each red rabbit's change in your code.

Run with `--andon 25`, the same verification ends with exit status 1 and the line `Andon cord pulled: the miss rate, 26.09%, is over 25% (andon).`, and a CI job that runs it fails the build on that status. `pym` pulls the [andon](docs/reference/glossary.md#andon) cord, and the people who land commits answer it. In the tutorial [Find the defects your poka-yokes miss](docs/tutorials/find-what-your-poka-yokes-miss.md), you take this shop through those countermeasures, until the miss rate is in the green [zone](docs/reference/glossary.md#zone).

## Compatibility

| Item | Supported |
| - | - |
| Ruby that runs your poka-yokes | 4.0 and 4.1 |
| Test runners | Minitest 6, and rspec-core 3.13 or a later 3.x release |
| Rails | Through Minitest or RSpec |
| Linux | x86_64 and ARM64, with glibc 2.28 or later, or with musl |
| macOS | Apple silicon |
| Windows | x64 and ARM64 |

`pym` runs your poka-yokes on Ruby 3.3 and 3.4 too, but Poka-Yoke Mutation doesn't support them, and `pym` prints a notice at the start of each verification there. RubyGems refuses to install it on a Ruby older than 3.3. [Supported Rubies, test runners, and systems](docs/reference/supported-rubies-and-systems.md) has what `pym` does outside this table, and the problems known on Ruby 3.3 and 3.4.

On Windows, where Ruby has no `fork`, `pym` refuses a Minitest class that includes `ActiveSupport::Testing::Isolation`, because Rails would run its poka-yokes in a new process that loads your unchanged code.

`pym` doesn't make red rabbits from ERB templates.

## Installation

`pym` comes as a gem for each platform, which contains the Ruby that runs `pym` itself. It isn't on RubyGems.org, and it doesn't go in your project's `Gemfile`.

1. From the [latest release](https://github.com/setdef/PokaYokeMutation/releases/latest), download the gem for the platform of your project's Ruby, which can differ from your computer's, and `SHA256SUMS`, and check the gem against `SHA256SUMS`. In your project's folder, `ruby -e "puts Gem::Platform.local"` prints that platform. A gem for another platform installs, and then `pym` stops with `Gem::GemNotFoundException`.
2. In your project's folder, so that your Ruby version manager picks the project's Ruby, install the gem from the file. On Linux, for example:

   ```console
   $ gem install --local --no-document pym-0.1.2-x86_64-linux.gem
   Successfully installed pym-0.1.2-x86_64-linux
   1 gem installed
   ```

3. Check that it runs:

   ```console
   $ pym --version
   0.1.2
   ```

`pym` runs your poka-yokes on the Ruby that you installed it with, inside your project's bundle, so install it with each Ruby whose poka-yokes you verify. [How to install Poka-Yoke Mutation](docs/how-to/install-pym.md) has the checksum command for each system, the man page, and the shell completions.

## Usage

Run `pym` by name in your project's folder, not through `bundle exec`.

1. **Write a configuration file, if you want one.** `pym init` writes `.config/pym/config.kdl` with the test runner it chose from your `test/` or `spec/` folder and the default reporters. The file is optional: without it, each option has its default.

   ```console
   $ pym init --no-input
   Wrote .config/pym/config.kdl, with the test runner "minitest" and the reporters "clear-text", "progress", and "html". Every other option has its default, and pym verify reads the file.
   $ cat .config/pym/config.kdl
   test-runner minitest
   reporters clear-text progress html
   ```

2. **Verify your poka-yokes.** `pym verify` makes red rabbits from the Ruby files in `lib/` and `app/`, and `-s` limits a [verification](docs/reference/glossary.md#verification) to the files you name, as in `pym verify -s lib/invoice.rb`. It writes the log to the terminal and to `reports/mutation/mutation.html`, and leaves your files as they are: it builds the red rabbits in a temporary folder, and deletes the folder when it ends. It runs several processes at once, and sets the `PYM_WORKER` environment variable to a different number in each, so that poka-yokes that share a database, a file, or a port can use one each; [How to give each process its own database, port, or files](docs/how-to/keep-processes-apart.md) has the steps.
3. **Answer each miss** with its [countermeasure](docs/reference/glossary.md#countermeasure): strengthen a poka-yoke, implement one, or remove the code. Where your team accepts a red rabbit, grant a [deviation permit](docs/reference/glossary.md#deviation-permit), a `# pym permit` comment with your reason, and `pym` lists that red rabbit as `Ignored` instead.
4. **Fail the CI build when the miss rate rises.** Set `andon` in the configuration file, or give `--andon`, and `pym verify` exits with status 1 when the miss rate is over it. Status 2 means that `pym` couldn't finish the verification, and [How to fix a verification that ends with status 2](docs/how-to/fix-a-verification-that-cant-finish.md) has what to do for each cause. With `incremental`, `pym` reuses the results it stored in the last verification wherever they still hold, so the next verification runs fewer red rabbits through your poka-yokes.
5. **See red rabbits while you write.** `pym serve stdio` answers Stryker Mutator's extension for Visual Studio Code, which shows each red rabbit at its line.

`pym help` lists the commands, and `pym help verify` lists every flag.

## Documentation

The [documentation](docs/README.md) has four kinds of page:

- [Tutorials](docs/tutorials/README.md): lessons on the example shop, from a first verification to a Rails app, CI, and your editor.
- [How-to guides](docs/how-to/README.md): steps for a task in your own project, such as choosing the files to verify, speeding up a verification, or sending the log to the Stryker Dashboard.
- [Reference](docs/reference/README.md): the commands and options, the configuration file, the language constructs `pym` changes, the statuses and miss rates, the logs, and the supported Rubies and systems.
- [Explanation](docs/explanation/README.md): why `pym` works as it does, and how to choose the values it leaves to you.

This README and the documentation describe the code on `trunk`. The [changelog](CHANGELOG.md) lists what changed in each release, and its Unreleased section lists what is on `trunk` and in no release yet.

## Getting help

Ask on the [Poka-Yoke Mutation forum](https://forum.setdef.com/c/pym/16), for questions and for bugs. Say what you ran, what `pym` printed, the version that `pym --version` prints, your Ruby version, and your operating system. When `pym` stops because of a bug in it, it prints a bug report: post that too. Report a security vulnerability privately, as [SECURITY.md](SECURITY.md) says.

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) has the rules for changing Poka-Yoke Mutation, for people and for the AI agents they run, and the [contributor documentation](docs/contributors/README.md) explains how the code works inside, and why.

## License

Poka-Yoke Mutation is copyright 2026 setdef, under the [Apache License 2.0](LICENSE). Files copied from other projects keep their own licenses, which `REUSE.toml` and the files' comments list, following the [REUSE Specification](https://reuse.software/spec-3.3/). The HTML log that `pym` writes contains the viewer from the mutation-testing-elements package, which bundles code under the Apache License 2.0, 0BSD, BSD-3-Clause, and MIT licenses. A comment at the start of its script lists each copyright and license, so a log you publish includes them.

## How this was made

I use three words for how code and prose comes to exist. Code or prose I wrote, I typed by hand, with nothing generated. Code or prose I wrought, an AI agent generated while I iterated with it, and I reviewed every change before committing it, so I take responsibility for every diff. Code or prose I requested, an agent built with little or no review from me, in the style of a "dark factory."

The code, tests, and documentation of **Poka-Yoke Mutation**, this README included, were requested. Agents built them from my goals and decisions, with little review of the diffs. In place of review, the project's rules require test-driven development with each new test seen to fail first, 100% test coverage of every file, RubyCritic, RuboCop, Steep, documentation coverage, and `reuse lint` with no errors or warnings, a run of the tests on Ruby 4.0 before each push, and the full build on Linux, macOS, and Windows after it. [declare-ai.org](https://declare-ai.org/1.0.0/total.html).
