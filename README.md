# Poka-Yoke Mutation

[![Certified Shovelware](https://justin.searls.co/img/shovelware.svg)](https://justin.searls.co/shovelware/)
[![Latest release](https://img.shields.io/github/v/release/setdef/PokaYokeMutation)](https://github.com/setdef/PokaYokeMutation/releases/latest) [![CI](https://github.com/setdef/PokaYokeMutation/actions/workflows/ci.yml/badge.svg?branch=trunk)](https://github.com/setdef/PokaYokeMutation/actions/workflows/ci.yml)
[![Forum: Discussion](https://img.shields.io/badge/forum-discussion-5865F2.svg?logo=discourse)](https://forum.setdef.com/tags/c/pym/16/discussion) [![Forum: Bug Reports](https://img.shields.io/badge/forum-bug_reports-4954d5.svg?logo=discourse)](https://forum.setdef.com/tags/c/pym/16/bug) [![Forum: Announcements](https://img.shields.io/badge/forum-announcements-3b44ac.svg?logo=discourse)](https://forum.setdef.com/tags/c/pym/16/announcement)

Know when green means safe.

https://github.com/user-attachments/assets/f1e211d6-ddd5-483e-889e-363c604a470d

**Poka-Yoke Mutation** shows you the [defects](docs/reference/glossary.md#defect) that your [poka-yokes](docs/reference/glossary.md#poka-yoke), your automated tests, would let through.

Its command, `pym`, makes [red rabbits](docs/reference/glossary.md#red-rabbit). Each one is your code with one defect put there on purpose, such as a `>` where you wrote `>=`. `pym` runs each red rabbit through your poka-yokes. If a poka-yoke fails, it rejects the red rabbit. If none does, that defect could reach your users, and `pym` shows you the line, the change, and any poka-yokes that ran it.

It's mutation testing for Ruby and ERB, free and open source. It works on Ruby projects that use [Minitest](https://github.com/minitest/minitest) or [RSpec](https://rspec.info), Rails apps included.

## How Poka-Yoke Mutation compares

- **See what 100% coverage misses.** With [SimpleCov](https://github.com/simplecov-ruby/simplecov), you learn which lines your poka-yokes run. With PYM, you learn which of those lines could be wrong while every poka-yoke still passes.
- **Trust your tests, whoever wrote them.** In a code review, you judge a poka-yoke (test) by reading it, even one an agent wrote a minute ago. With PYM, you watch it reject a defect, or let one through.
- **Free at work, too.** [mutant](https://github.com/mbj/mutant) is free for public open source projects, and commercial use takes a subscription for each developer. PYM is free on every project, closed source included.
- **Windows developers welcome.** mutant supports Linux and macOS. With PYM, your whole team can verify its poka-yokes, on Windows as well.
- **Rails views, not only models.** A wrong condition in an ERB template reaches your users like any other bug. PYM makes red rabbits from your templates too.

Take [a log-summary program](benchmark/strykers/harness/bench-rb/) whose 311 poka-yokes run every line and every branch. `pym` makes 1,874 red rabbits from it, and the poka-yokes miss 92 of them.

## A first example

Acme's shop takes ten percent off an order from $100 up. Here is its invoice, with amounts in cents:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
# lib/invoice.rb
class Invoice
  def initialize(subtotal)
    @subtotal = subtotal
  end

  # Ten percent off, from $100 up.
  def total
    (@subtotal >= 100_00) ? @subtotal * 90 / 100 : @subtotal
  end
end
```
<!-- SPDX-SnippetEnd -->

Its two poka-yokes check an order of $50 and an order of $200:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
assert_equal(50_00, Invoice.new(50_00).total)
assert_equal(180_00, Invoice.new(200_00).total)
```
<!-- SPDX-SnippetEnd -->

Both pass, and SimpleCov, with branch coverage on, reports 100%:

```text
Line coverage: 5 / 5 (100.00%)
Branch coverage: 2 / 2 (100.00%)
```

Now run `pym verify`. `pym` makes 13 red rabbits from this class. The poka-yokes reject 12 of them, and [falsely accept](docs/reference/glossary.md#falselyaccepted) this one:

```text
[FalselyAccepted] EqualityOperator
lib/invoice.rb:9:6
-       (@subtotal >= 100_00) ? @subtotal * 90 / 100 : @subtotal
+       (@subtotal > 100_00) ? @subtotal * 90 / 100 : @subtotal
Controls:
    test_full_price_for_a_small_order
    test_ten_percent_off_a_big_order
```

With `>` in place of `>=`, a customer whose order comes to exactly $100 pays full price, and both poka-yokes still pass. They ran the changed line, so they are the red rabbit's [controls](docs/reference/glossary.md#controls), but neither one checks an order of $100. Add one that does:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
assert_equal(90_00, Invoice.new(100_00).total)
```
<!-- SPDX-SnippetEnd -->

Run `pym verify` again, and the new poka-yoke rejects the red rabbit:

```text
All poka-yokes/invoice_test.rb
  ✓ test_full_price_for_a_small_order (rejected 6)
  ✓ test_ten_percent_off_a_big_order (rejected 6)
  ✓ test_ten_percent_off_from_100_dollars (rejected 1)
```

## Compatibility

| What | Supported |
| - | - |
| The Ruby that runs your poka-yokes | 4.0 and 4.1 |
| Minitest | 6 |
| RSpec | rspec-core 3.13, or a later 3.x release |
| Linux | x86_64 and ARM64, with glibc 2.28 or later |
| macOS | Apple silicon |
| Windows | x64 and ARM64 |

On Windows, `pym` can't make red rabbits from ERB templates, so leave them out of [`scope`](docs/reference/pym-config-kdl.md#scope) there. [Supported Rubies, test runners, and systems](docs/reference/supported-rubies-and-systems.md) has the details, and what happens on Ruby 3.3 and 3.4.

## Installation

1. Open the [latest release](https://github.com/setdef/PokaYokeMutation/releases/latest), and download the gem for your computer:

   | Your computer | The end of the gem's name |
   | - | - |
   | Mac with Apple silicon | `arm64-darwin.gem` |
   | Linux on x86_64 | `x86_64-linux.gem` |
   | Linux on ARM64 | `aarch64-linux.gem` |
   | Windows on x64 | `x64-mingw-ucrt.gem` |
   | Windows on ARM64 | `aarch64-mingw-ucrt.gem` |

2. In your project's folder, install the gem with your project's Ruby:

   ```sh
   gem install --local --no-document ~/Downloads/pym-*.gem
   ```

   On Windows, type the gem's full path.

3. Check that `pym` runs:

   ```sh
   pym --version
   ```

Leave `pym` out of your `Gemfile`, and run it by name, without `bundle exec`. If you use [mise](https://mise.jdx.dev), it can download and install `pym` for you: [How to install Poka-Yoke Mutation](docs/how-to/install-pym.md) has the lines for your `mise.toml`, how to check the gem's SHA-256, and the shell completions.

## Usage

![Pym, the red rabbit, feeds a punched paper tape into a machine of gears and gauges, whose arms sort green balls into a basket and red balls into a crate.](docs/images/sorting-machine.webp)

### Verify your poka-yokes

In your project's folder, run:

```sh
pym verify
```

`pym` makes red rabbits from the Ruby and ERB files in `lib/` and `app/`. It runs your unchanged code through your poka-yokes once, and every one has to pass. Then it runs the red rabbits through them.

`pym` prints each miss in your terminal, and writes `reports/mutation/mutation.html`, a page that shows each red rabbit in your code. On the page, a miss is marked `Survived`, or `NoCoverage` where no poka-yoke ran the line. Add `reports/` to your `.gitignore`.

`pym` runs your poka-yokes in several processes at once. If they share a database, a port, or a folder, [give each process its own](docs/how-to/keep-processes-apart.md) first, as [a Rails app](docs/how-to/verify-a-rails-app.md) needs, or run one process at a time with `pym verify -c 1`.

While you work on one file, have `pym` make red rabbits from that file alone:

```sh
pym verify -s lib/invoice.rb
```

### Answer each miss

Each [miss](docs/reference/glossary.md#miss) calls for a [countermeasure](docs/reference/glossary.md#countermeasure): strengthen a poka-yoke, implement one for code that none runs, or remove code that nothing needs. [How to choose a countermeasure for a miss](docs/how-to/answer-a-miss.md) shows how to tell which.

When a defect doesn't matter, such as a reworded log message, accept it with a [deviation permit](docs/how-to/grant-a-permit.md): a comment in your code that gives your reason.

### Fail your CI build when the miss rate is too high

Your [miss rate](docs/reference/glossary.md#miss-rate) is the share of red rabbits that your poka-yokes missed, so lower is better. Choose the highest one your team accepts, and set it as `andon` in `.config/pym/config.kdl`, the optional file for `pym`'s settings. `pym init` writes one to start from.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
andon 5
```
<!-- SPDX-SnippetEnd -->

Over that rate, `pym` pulls the [andon](docs/reference/glossary.md#andon) cord: it exits with status 1, so your CI build can fail.

```text
Andon cord pulled: the miss rate, 7.69%, is over 5% (andon).
```

[How to fail your CI build when `pym` pulls the andon cord](docs/how-to/fail-the-ci-build.md) has a complete [GitHub Actions](https://docs.github.com/en/actions) job.

### Reuse stored results

To spend less time on your next [verification](docs/reference/glossary.md#verification), run `pym verify --incremental`. `pym` stores the results, and [reuses the ones that still hold](docs/how-to/reuse-results.md).

### See red rabbits in your editor

In [Visual Studio Code](https://code.visualstudio.com), you can [see each red rabbit at its line](docs/how-to/see-red-rabbits-in-an-editor.md) while you write the poka-yoke that rejects it.

### Upgrade

Install the later release's gem the way you installed the first. [How to upgrade Poka-Yoke Mutation](docs/how-to/upgrade-pym.md) shows how to check your configuration file against it.

## Documentation

- [Tutorials](docs/tutorials/README.md): lessons on an example shop. Start with [Find the defects your poka-yokes miss](docs/tutorials/find-what-your-poka-yokes-miss.md).
- [How-to guides](docs/how-to/README.md): steps for a task in your project, such as a faster verification or a Rails app's databases.
- [Reference](docs/reference/README.md): every [command and flag](docs/reference/pym-command.md), [option](docs/reference/pym-config-kdl.md), and [change that `pym` makes to your code](docs/reference/language-constructs.md), and the [Glossary](docs/reference/glossary.md).
- [Explanation](docs/explanation/README.md): why `pym` works as it does, and [how to choose the miss rate you accept](docs/explanation/zones-and-the-andon-cord.md).
- [Poka-Yoke Mutation for those coming from Stryker Mutator](docs/reference/coming-from-stryker-mutator.md): where to start if you've used a Stryker Mutator tool.
- [Changelog](CHANGELOG.md): what changed in each release.

## Help and bug reports

Ask a question or report a bug on [the forum](https://forum.setdef.com/c/pym/16). For a bug, include the command you ran, everything `pym` printed, the output of `pym --version` and `ruby -v`, and your operating system.

Report a vulnerability privately, as [SECURITY.md](SECURITY.md) describes.

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) has the rules for every change, and the [contributor documentation](docs/contributors/README.md) has the setup and the design.

## License

Poka-Yoke Mutation is under the [Apache License 2.0](LICENSE). You can use it on any project, commercial and closed-source ones included.

## How this was made

I use three words for how code and prose comes to exist. Code or prose I wrote, I typed by hand, with nothing generated. Code or prose I wrought, an AI agent generated while I iterated with it, and I reviewed every change before committing it, so I take responsibility for every diff. Code or prose I requested, an agent built with little or no review from me, in the style of a "dark factory."

The code, poka-yokes, and documentation of Poka-Yoke Mutation, this README included, were requested. In place of review, the project's rules require every change to pass its quality gates: 100% line and branch coverage for each file, type checks with [Steep](https://github.com/soutaro/steep), and the linters [RuboCop](https://rubocop.org) and [RubyCritic](https://github.com/whitesmith/rubycritic). [declare-ai.org](https://declare-ai.org/1.0.0/total.html).
