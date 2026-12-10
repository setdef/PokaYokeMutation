# How to give each process its own database, port, or files

![Pym, the red rabbit, sets two wooden planks between two bowls, one catching a green drop and the other a yellow drop, to keep them apart.](../images/divider-planks.webp)

`pym` runs [red rabbits](../reference/glossary.md#red-rabbit) through your [poka-yokes](../reference/glossary.md#poka-yoke) in several processes at once. This guide is for poka-yokes that pass when your test runner runs them, one process at a time, but that share something only one process can use at once: a folder, a port, a database, or a service. It ends with each process using one of its own, or with `pym` running one process at a time.

For a Rails app's database, follow [How to verify the poka-yokes of a Rails app](verify-a-rails-app.md), which has the Rails steps.

## What a collision does to a verification

When two processes run poka-yokes that write the same folder, listen on the same port, or change the same database, one process can make a poka-yoke fail in the other. A poka-yoke that fails [rejects](../reference/glossary.md#rejected) the red rabbit in its process, whatever made it fail. So a red rabbit that your poka-yokes would [falsely accept](../reference/glossary.md#falselyaccepted) can come out rejected, and the [miss rate](../reference/glossary.md#miss-rate) comes out lower than it is.

`pym` runs the [green rabbit test](../reference/glossary.md#green-rabbit-test) in one process, so nothing collides there. Collisions show only among the red rabbits, and which red rabbits a collision affects depends on which processes run at the same moment. That changes with the computer, its load, and the number of processes, so the counts change from one [verification](../reference/glossary.md#verification) to the next.

## Check whether your processes collide

1. Add `json` to `reporters` for this verification, and run it:

   ```sh
   pym verify --reporters clear-text,json
   ```

2. Count the errors about a shared resource in `reports/mutation/mutation.json`, which gives the reason for each red rabbit's status:

   ```sh
   grep -oE 'Errno::[A-Z]+|database is locked' reports/mutation/mutation.json | sort | uniq -c
   ```

   Each points to a collision: `Errno::EADDRINUSE` for a port that another process holds, `Errno::ENOENT` for a file or folder that another process removed, or `database is locked` for a database. The clear-text log doesn't show why a red rabbit was rejected, and a red rabbit's own change can cause some of these errors too, so go on to the next step to be sure.

3. Run one process at a time, and count again:

   ```sh
   pym verify --reporters clear-text,json -c 1
   grep -oE 'Errno::[A-Z]+|database is locked' reports/mutation/mutation.json | sort | uniq -c
   ```

   In one process, nothing collides. If an error from step 2 is gone, or the counts of rejected and falsely accepted red rabbits differ between the two verifications, your processes collide.

## Give each process a resource of its own

`pym` gives each process that runs your poka-yokes a slot number in the environment variable `PYM_WORKER`: a whole number from 0, as text, that no other process running at the same moment has. Name the folder, port, or database from it. A slot number is free again once its process ends, and a later process gets it, so start each poka-yoke from a clean state, as the example in this section does. [Slots](../reference/processes.md#slots) has the rest of the variable's rules.

Read `PYM_WORKER` when a poka-yoke runs, in `setup`, and never when the file loads.

> **Why not when the file loads?** Where Ruby can fork, as on Linux and macOS, `pym` loads your code and poka-yokes once, in a process without `PYM_WORKER`, and forks most processes from it, so a value read while the file loaded is the same in every forked process. Reading it in `setup` is right in every process. [Reading `PYM_WORKER`](../reference/processes.md#reading-pym_worker) has the details.

### A folder

In this example, a poka-yoke of Acme's shop exports an invoice to a folder of text files, and checks what is in the folder. Each process removes and fills a folder of its own, such as `tmp/exports-2`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
# The poka-yokes of Invoice#export.
class InvoiceExportTest < Minitest::Test
  # An empty folder for this process's exports, named from its slot number.
  def setup
    @exports = "tmp/exports-#{ENV.fetch('PYM_WORKER', '0')}"
    FileUtils.rm_rf(@exports)
  end

  # Exporting an invoice writes one file to the folder.
  def test_export_writes_one_file
    Invoice.new(number: 1042, due_on: Date.new(2026, 3, 31)).export(@exports)

    assert_equal(["invoice-1042.txt"], Dir.children(@exports))
  end
end
```
<!-- SPDX-SnippetEnd -->

When your test runner runs the poka-yokes without `pym`, `PYM_WORKER` is unset, and `ENV.fetch` returns the default, `"0"`.

With either of two forms that look right, the processes still collide:

- A fixed folder, such as `"tmp/exports"`, is the same in every process, so one process's `setup` removes the file that another process's poka-yoke has just written.
- A constant named from `PYM_WORKER`, such as `EXPORTS = "tmp/exports-#{ENV.fetch('PYM_WORKER', '0')}"` in the class body, is set while the file loads, so where Ruby forks, every forked process gets the folder `tmp/exports-0`.

In RSpec, read the slot number in a `before` hook, which runs before each example as `setup` does.

### A port

In `setup`, add the slot number to the port that a poka-yoke listens on, as in `4567 + Integer(ENV.fetch("PYM_WORKER", "0"))`: 4567 in slot 0, 4568 in slot 1, and so on. Pick a first port with room above it for as many processes as `pym` runs.

Where the code under test can learn its port from the server, listen on port 0 instead: the system chooses a free port for each process, with no need for `PYM_WORKER`.

### A database or a service

Name the database that your poka-yokes connect to from the slot number, such as `shop_test_2`, and connect in `setup` or later, never while the file loads, for the reason in **Why not when the file loads?** Create the database there if it doesn't exist, and clear what an earlier process left in it. For a service that several processes reach, such as a cache or a queue, give each process a part of it named from the slot number: a key prefix, a database number, or a queue name. A process that your poka-yokes start inherits `PYM_WORKER`, so a server they start can read it too.

## Or run one process at a time

When a resource can't be given to each process, have `pym` run one process at a time, with [`concurrency`](../reference/pym-config-kdl.md#concurrency) in `.config/pym/config.kdl`:

```kdl
concurrency 1
```

Or give `-c 1` for one verification. Nothing collides, but the verification takes longer, because `pym` runs the red rabbits through your poka-yokes one after another. [How to make a verification take less time](speed-up-a-verification.md) has other ways to win the time back.

## Check the result

Run the two verifications from [Check whether your processes collide](#check-whether-your-processes-collide) again. With each process using a resource of its own, the errors about a shared resource are gone, and the counts of rejected and falsely accepted red rabbits are the same at any concurrency.
