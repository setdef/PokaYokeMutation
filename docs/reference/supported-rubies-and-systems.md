# Supported Rubies, test runners, and systems

![Pym, the red rabbit, leaps past two cracked stone pedestals marked I and III, each barred with a wooden barricade, to fit a crate marked with a ruby onto the tallest pedestal, marked IV.](../images/pedestals.webp)

This page lists the Rubies, test runners, and systems that **Poka-Yoke Mutation** supports, what `pym` does with the ones it doesn't, and the problems known on Ruby 3.3 and 3.4.

Two Rubies take part in a [verification](glossary.md#verification). Your project's Ruby runs your [poka-yokes](glossary.md#poka-yoke), and the Ruby rows on this page are about that one. `pym` itself runs on a Ruby that its gem carries, which you don't choose. [How to install Poka-Yoke Mutation](../how-to/install-pym.md) says how `pym` finds your project's Ruby.

## What is supported

| Item | Supported | Otherwise |
| - | - | - |
| Ruby that runs your poka-yokes | 4.0 and 4.1 | See the next three rows |
| Ruby 3.3 and 3.4 | Unsupported | `pym` runs, and prints a notice |
| Ruby older than 3.3 | No | RubyGems and Bundler refuse to install `pym` |
| Ruby newer than 4.1 | No | `pym` stops with exit status 2 |
| Minitest | 6 | `pym` stops with exit status 2 |
| rspec-core | 3.13, or a later 3.x release | `pym` stops with exit status 2 |
| Rails | Through Minitest or RSpec | See [Rails](#rails) |
| Linux | x86_64 and ARM64, with glibc 2.28 or later | No gem for other Linux platforms |
| macOS | Apple silicon (arm64) | No gem for Intel Macs |
| Windows | x64 and ARM64 | No gem for 32-bit Windows |

## Rubies

`pym` parses each file in [scope](glossary.md#scope) with the syntax of the Ruby that runs your poka-yokes, so it reads your code as that Ruby does.

### Ruby newer than 4.1

`pym` can't parse the syntax of a Ruby newer than 4.1. It ends the verification with [exit status 2](pym-command.md#exit-statuses-of-pym-verify) before any [red rabbit](glossary.md#red-rabbit) runs through your poka-yokes, and says why. For a Ruby whose version is 4.2.0:

```text
pym parses your files with Prism 2.1.0, which can't parse the syntax of Ruby 4.2.0. Run your poka-yokes on Ruby 3.3 to 4.1, or install a release of pym whose Prism parses the syntax of Ruby 4.2.0.
```

### Ruby 3.3 and 3.4

`pym` installs and runs on Ruby 3.3 and 3.4, but Poka-Yoke Mutation doesn't support them. At the start of every verification on one of them, `pym` prints one line, whatever the log level, which begins:

```text
Poka-Yoke Mutation doesn't support Ruby 3.4.8, the Ruby that runs your poka-yokes.
```

The rest of the line gives the web address of a list of the problems found on these Rubies, which are under [Known problems on Ruby 3.3 and 3.4](#known-problems-on-ruby-33-and-34). The verification then goes on.

### Ruby older than 3.3

The gem declares that it needs Ruby 3.3 or later, so RubyGems and Bundler refuse to install it on an older Ruby.

## Test runners

| Test runner | Release it takes |
| - | - |
| `minitest` | Minitest 6 |
| `rspec` | rspec-core 3.13, or a later 3.x release |

In the [green rabbit test](glossary.md#green-rabbit-test), `pym` checks the release of the framework that your poka-yokes load. With a release that the test runner doesn't take, `pym` ends the verification with exit status 2 and names the release it found and the one it takes. For example, with Minitest 5 in a project's bundle:

```text
Your poka-yokes loaded Minitest 5.26.2, and the minitest test runner takes Minitest 6, so pym can't run red rabbits through them. Require a release that it takes in your Gemfile, such as gem "minitest", "~> 6.0", or, in a project with no Gemfile, install one with gem install minitest -v "~> 6.0".
```

[How to choose the poka-yokes](../how-to/choose-the-poka-yokes.md) says how to choose the test runner.

### Rails

`pym` verifies a Rails app's code through its Minitest or RSpec poka-yokes. It checks the release of Minitest or rspec-core, and not the release of Rails. Where Ruby has no `fork`, as on Windows, `pym` refuses a Minitest class that includes `ActiveSupport::Testing::Isolation`; [The processes that run your poka-yokes](processes.md) has the details. [How to verify the poka-yokes of a Rails app](../how-to/verify-a-rails-app.md) has the steps.

## Systems

`pym` installs as a platform gem, which carries the program and the Ruby it runs on. There is a gem for each of five platforms:

| System | RubyGems platform |
| - | - |
| Linux on x86_64, with glibc 2.28 or later | `x86_64-linux` |
| Linux on ARM64, with glibc 2.28 or later | `aarch64-linux` |
| macOS on Apple silicon | `arm64-darwin` |
| Windows on x64 | `x64-mingw-ucrt` |
| Windows on ARM64 | `aarch64-mingw-ucrt` |

The glibc Linux gems run on glibc 2.28 or later, which Debian 10, AlmaLinux 8, Ubuntu 20.04, and the releases after them have. `ldd --version` prints the version of your glibc.

What differs between them:

| What | Linux | macOS | Windows |
| - | - | - | - |
| The process for each red rabbit | Forked from a process that loaded your code | Forked from a process that loaded your code | Started fresh, and loads your code |
| A Minitest class with `ActiveSupport::Testing::Isolation` | Runs, unless `NO_FORK` is set | Runs, unless `NO_FORK` is set | Refused |
| An ERB template in [scope](glossary.md#scope) | Red rabbits from the Ruby in its tags | Red rabbits from the Ruby in its tags | Refused: `pym` stops with exit status 2, because Herb, which finds a template's tags, doesn't install on Windows |
| The program that [`open-report`](pym-config-kdl.md) opens the live log with | `xdg-open` | `open` | Explorer |

On Windows, each process that runs red rabbits takes longer by the time your project takes to load, because it loads your code again. [The processes that run your poka-yokes](processes.md) describes each kind of process.

## Known problems on Ruby 3.3 and 3.4

These problems happen on Ruby 3.3 and 3.4, and not on Ruby 4.0 or later.

### A poka-yoke that starts a Ractor fails

**What happens.** When code that a poka-yoke runs calls `Ractor.new`, the call raises `NameError: uninitialized constant Ractor::Port`, because `pym` uses `Ractor::Port`, which Ruby 4.0 added. The poka-yoke fails on your unchanged code in the green rabbit test, so `pym` reports it as a [false alarm](glossary.md#false-alarm) and ends the verification with exit status 2. On Ruby 3.4.8, after the notice, `pym` prints:

```text
False alarm in the green rabbit test: the poka-yoke InvoiceTest#test_total_in_a_ractor rejected your unchanged code, so it can't show whether it rejects a red rabbit. If it shows a defect in your code, fix the code; if not, fix the poka-yoke or leave it out.
Error:
InvoiceTest#test_total_in_a_ractor:
NameError: uninitialized constant Ractor::Port
```

**What to do.** Run your poka-yokes on Ruby 4.0 or later. To stay on Ruby 3.3 or 3.4, leave the files of the poka-yokes that start a Ractor out of `minitest.test-files` or `rspec.test-files` in the [configuration file](pym-config-kdl.md).

### ERB fails in a Ractor

**What happens.** The ERB that Ruby 3.3 and 3.4 install, ERB 4.0, raises `Ractor::IsolationError` from `ERB.new` in any Ractor but the main one, because it reads the constant `ERB::NOT_GIVEN`, which isn't shareable. It does so with `pym` or without it. `ERB.new` doesn't raise there in ERB 6.0 and later on Ruby 3.3 and 3.4, and neither does `Erubi::Engine.new`.

**What to do.** Run your poka-yokes on Ruby 4.0 or later, or add ERB 6.0 or later to your Gemfile, as in `gem "erb", ">= 6.0"`.
