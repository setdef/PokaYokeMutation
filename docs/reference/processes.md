# The processes that run your poka-yokes

![Pym, the red rabbit, turns a valve on a riveted tank with a red porthole and gauges on top. Hoses join that tank, and a twin tank with a green porthole, to a console with a green light under a glass dome.](../images/console-and-chambers.webp)

`pym` never runs your [poka-yokes](glossary.md#poka-yoke) in its own process. It starts processes of your project's Ruby for them, each in your project's root folder, and gives each process that runs poka-yokes at the same moment as others a number in `PYM_WORKER` that none of the others has. [How to install Poka-Yoke Mutation](../how-to/install-pym.md) says which Ruby is your project's.

This page lists the processes in the order a [verification](glossary.md#verification) starts them, and what your poka-yokes can rely on in each. [How to give each process its own database, port, or files](../how-to/keep-processes-apart.md) and [How to verify the poka-yokes of a Rails app](../how-to/verify-a-rails-app.md) have the steps for the usual collisions, and [About the steps of a verification](../explanation/inside-a-verification.md) explains why `pym` works this way.

| Process | Linux and macOS | Windows |
| - | - | - |
| The loading process | Loads your code and poka-yokes once | Not started |
| The [green rabbit test](glossary.md#green-rabbit-test)'s process | Forked from the loading process | Started fresh |
| A runtime [red rabbit](glossary.md#red-rabbit)'s process | Forked from the loading process | Started fresh, sometimes ahead of its turn |
| A [static red rabbit](glossary.md#static-red-rabbit)'s process | Started fresh | Started fresh |

Each entry has the same parts: what runs in the process, when it starts and ends, and what `PYM_WORKER` holds there.

## The loading process

**What runs there.** Ruby loads your code and your poka-yokes' files, once. The process never runs a poka-yoke. Every process that `pym` forks starts from what this process loaded.

**When it starts and ends.** On Linux and macOS only, where Ruby has `fork`, before the green rabbit test. `pym` gives it 300 seconds to load, and ends the verification with [exit status 2](pym-command.md#exit-statuses-of-pym-verify) when it takes longer or ends while it loads. It ends once every red rabbit has run through your poka-yokes.

**`PYM_WORKER`.** Not set. So a value that your code or a poka-yoke's file computes from `PYM_WORKER` as it loads is the same in every forked process, as [Reading `PYM_WORKER`](#reading-pym_worker) shows.

## The green rabbit test's process

**What runs there.** The green rabbit test: every poka-yoke once, with your unchanged code, stopping after the first that fails.

**When it starts and ends.** Before any red rabbit's process, and alone: no other process runs your poka-yokes while it runs. On Linux and macOS, `pym` forks it from the loading process; on Windows, `pym` starts it fresh. It ends when the green rabbit test ends. `pym` ends the verification with exit status 2 when a poka-yoke fails, when the process crashes, when the poka-yokes run past [`green-rabbit-test-timeout-minutes`](pym-config-kdl.md#green-rabbit-test-timeout-minutes), or when the process hasn't started a poka-yoke within 300 seconds.

**`PYM_WORKER`.** `0`.

## A red rabbit's process

**What runs there.** One red rabbit runs through its [controls](glossary.md#controls), or, for a static red rabbit, through every poka-yoke that accepted your unchanged code in the green rabbit test. Each process runs one red rabbit through its poka-yokes and ends: no process runs a poka-yoke after another red rabbit's. With [`max-test-runner-reuse`](pym-config-kdl.md#max-test-runner-reuse) above 1, a runtime red rabbit's process runs up to that many red rabbits through their poka-yokes, one after another.

**When it starts and ends.** After the green rabbit test: every runtime red rabbit's process first, then every static red rabbit's.

- **A runtime red rabbit on Linux and macOS:** `pym` forks the process from the loading process, so it starts with your code and poka-yokes loaded.
- **A runtime red rabbit on Windows:** `pym` starts the process fresh, and the process loads your code and poka-yokes itself. While [`concurrency`](pym-config-kdl.md#concurrency) processes run red rabbits through their poka-yokes, `pym` starts one more process for each processor they leave free, and at most `concurrency` more. Each of those loads your code with no red rabbit in it, then waits for its turn.
- **A static red rabbit, on every system:** `pym` starts the process fresh, with the red rabbit in your code before its files load, because the code that a static red rabbit changes runs only while its file loads.

A process ends when its last poka-yoke ends, or when `pym` kills it: at the red rabbit's time limit, whose formula is in [`timeout-ms`](pym-config-kdl.md#timeout-ms), or when the process hasn't started a poka-yoke within 300 seconds. On Linux and macOS, the kill reaches the processes that your poka-yokes started too. On Windows, it reaches the red rabbit's process alone, and what your poka-yokes started there ends when `pym` ends. A red rabbit whose process crashes, or hasn't started a poka-yoke within 300 seconds, has the status [`RuntimeError`](statuses-counts-and-miss-rates.md).

**`PYM_WORKER`.** The process's slot, from before its red rabbit's first poka-yoke: from the start of a process started fresh, and from the fork of a forked one.

## Slots

A slot is a whole number from 0, as a string in `PYM_WORKER`, that no other process running your poka-yokes at the same moment holds. `pym` gives each process the lowest number that no running process holds, and the number is free again once that process has ended. So two processes that run at the same moment never read the same `PYM_WORKER`, and a later process reads a number that an earlier one read.

| Processes | Highest slot |
| - | - |
| Runtime red rabbits, on Linux and macOS | `concurrency` − 1 |
| Runtime red rabbits, on Windows | `concurrency` − 1, plus one for each process waiting for its turn: at most 2 × `concurrency` − 1 |
| Static red rabbits, on every system | `concurrency` − 1 |

A process that waits for its turn on Windows holds its slot while it waits.

### Reading `PYM_WORKER`

Read `PYM_WORKER` while a poka-yoke runs, as in a setup method or a helper that a poka-yoke calls, never in code that runs once as a file loads. Outside `pym`, as under `bundle exec rake test`, `PYM_WORKER` isn't set, so give it a default.

For example, a folder for each process, for the invoices that the poka-yokes of Acme's shop write:

```ruby
# SPDX-SnippetBegin
# SPDX-SnippetCopyrightText: 2026 setdef
# SPDX-License-Identifier: MIT-0
# test/test_helper.rb
module InvoiceFolder
  # A folder that no other process running the poka-yokes at the same
  # moment writes to.
  def self.path
    File.join("tmp", "invoices-#{ENV.fetch('PYM_WORKER', '0')}")
  end
end
# SPDX-SnippetEnd
```

Computed as the file loads, the same folder is `tmp/invoices-0` in every forked process, because the loading process has no `PYM_WORKER`:

```ruby
# SPDX-SnippetBegin
# SPDX-SnippetCopyrightText: 2026 setdef
# SPDX-License-Identifier: MIT-0
# Wrong: on Linux and macOS, this line runs once, in the loading process,
# where PYM_WORKER isn't set, and every process that pym forks shares it.
INVOICE_FOLDER = File.join("tmp", "invoices-#{ENV.fetch('PYM_WORKER', '0')}")
# SPDX-SnippetEnd
```

## The environment of a process

Each process gets the environment that `pym` started with, except for the variables below. A forked process also keeps whatever your code changed in `ENV` while the loading process loaded it.

- `PYM_WORKER` holds the process's slot, whatever value `pym` started with. In a process that doesn't run poka-yokes, such as the loading process, `pym` removes it.
- `PYM_ACTIVE_RED_RABBIT` is for `pym` alone. In a static red rabbit's process, it holds that red rabbit's ID; in every other process, `pym` removes it.
- `STRYKER_DASHBOARD_API_KEY` is removed, so your poka-yokes never see the [Stryker Dashboard](reporters-and-logs.md)'s API key.
- `PYM_STARTER`, `PYM_PROJECT_RUBY`, and `PYM_PROJECT_RUBY_VERSION`, which hold how `pym` itself started and on which Ruby, are removed.

A process's standard output goes to the null device. Its standard error goes to `pym`, which shows its last lines as the reason of a red rabbit with `RuntimeError`, or of a green rabbit test that failed.

## How `concurrency` counts processes

`concurrency` is how many red rabbits' processes run their poka-yokes at once. The green rabbit test's process always runs alone, the loading process doesn't run poka-yokes, and a process that waits for its turn on Windows counts once its turn comes. Before the green rabbit test, `pym` also starts up to `concurrency` processes that check which red rabbits parse as Ruby; they don't load your code or run your poka-yokes. With `concurrency` set to 1, one process at a time runs your poka-yokes, and every `PYM_WORKER` is `0`.

## Test classes that Rails runs in a new process

Rails runs each test of a Minitest class that includes `ActiveSupport::Testing::Isolation` in a new process. It forks that process where Ruby has `fork`, and starts a new Ruby process where Ruby hasn't, as on Windows, or where the environment variable `NO_FORK` is set. A new Ruby process loads your code without the red rabbit, so `pym` can't run a red rabbit through such a class's poka-yokes. When it finds such a class as the poka-yokes load, `pym` stops the verification with exit status 2, and says which class. Verify where Ruby has `fork` and `NO_FORK` isn't set, or leave the class's file out of [`minitest.test-files`](pym-config-kdl.md#minitesttest-files).

## When `pym` ends

Every process of a verification ends when `pym` ends, however `pym` ends, a kill included, and so does every process that your poka-yokes started in one. [Supported Rubies, test runners, and systems](supported-rubies-and-systems.md) has the other differences between systems.
