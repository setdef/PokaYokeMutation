# How to make a verification take less time

![Pym, the red rabbit, wearing goggles, holds a stopwatch in one paw and cranks a large clockwork with the other, while sheets of plans blow around.](../images/stopwatch.webp)

This guide is for a [verification](../reference/glossary.md#verification) that takes too long for your work at the keyboard, or for your CI build. Four changes cut its time. In the order of how much they usually cut, they are: fewer files in [scope](../reference/glossary.md#scope), more processes at once, stored results, and fewer or faster [poka-yokes](../reference/glossary.md#poka-yoke) for each [red rabbit](../reference/glossary.md#red-rabbit) to run through. Start by reading where the time goes, then take the first change that fits. Where the verification still takes too long for every push, [end it after the green rabbit test](#end-the-verification-after-the-green-rabbit-test) there, and run a full one less often.

[About the steps of a verification](../explanation/inside-a-verification.md) explains why `pym` spends its time where it does.

## Read where the time goes

`pym` spends a verification's time in two places: the green rabbit test, and the red rabbits. Three parts of `pym verify`'s output show how much goes to each.

1. **The [green rabbit test](../reference/glossary.md#green-rabbit-test).** In every verification, before it makes any red rabbit, `pym` runs every poka-yoke once with your unchanged code. Its line starts with `In the green rabbit test,` and gives how many poka-yokes accepted your unchanged code, how long that took, and how many milliseconds of it went inside your poka-yokes and outside them. The times differ from one verification to the next, with the computer's load.

   Only fewer or faster poka-yokes cut this part. A narrower scope or stored results don't, because `pym` runs the whole green rabbit test every time.

2. **The red rabbits.** The [`progress` reporter](../reference/reporters-and-logs.md#progress) shows the time elapsed, the time that `pym` expects the rest to take, and how many red rabbits have run through your poka-yokes. When standard error isn't a terminal, as in CI, `pym` writes that line at most once every 10 seconds. If the remaining time is much longer than the green rabbit test took, most of the time goes to the red rabbits, and each change below cuts it. The table at the end of the log gives each file's red rabbits by status, and each of them is one more process that runs your poka-yokes.

3. **The poka-yokes behind each red rabbit.** The clear-text log starts with every poka-yoke and the count of red rabbits it rejected or was a [control](../reference/glossary.md#controls) of. After the red rabbits' entries, it gives the average count of poka-yokes that each red rabbit ran through. In Acme's shop ([`docs/examples/shop/coupons/`](../examples/shop/coupons/)), the log starts with:

   ```text
   All poka-yokes
     coupon_test.rb
       ✓ test_has_a_line_for_the_invoice (rejected 5)
       ✓ test_refuses_0_percent (rejected 4)
       ~ test_refuses_more_than_100_percent (control of 8)
       ~ test_takes_from_1_to_100_percent_off (control of 6)
       ✓ test_takes_its_percentage_off (rejected 4)
     invoice_test.rb
       ✓ test_coupon_comes_off_after_the_discount (rejected 22)
       ✓ test_discount_at_the_threshold (rejected 3)
       ✓ test_no_discount_below_the_threshold (rejected 4)
       ✓ test_not_overdue_on_the_day_it_is_due (rejected 3)
       ✓ test_overdue_after_the_day_it_is_due (rejected 2)
       ✓ test_subtotal_adds_each_line_item (rejected 1)
   ```

   and, after the entries:

   ```text
   Ran 1.33 poka-yokes per red rabbit on average.
   ```

   Many red rabbits run through a poka-yoke with a high count. If that poka-yoke is also slow, it is where the time goes.

## Narrow the scope while you work

`pym` makes red rabbits from each file in scope, and runs each one through its controls. When you work on one file, verify that file alone with [`-s`](../reference/pym-command.md#flags-of-pym-verify), which takes the place of [`scope`](../reference/pym-config-kdl.md#scope) in your configuration file for this verification:

```sh
pym verify -s lib/invoice.rb
```

In Acme's shop, `pym` then makes 35 red rabbits from `lib/invoice.rb`, in place of 60 from both files, and the [miss rate](../reference/glossary.md#miss-rate) is that file's alone. Keep the whole scope for the verification your CI build runs, so that its miss rate covers all your code.

To leave a folder out for good, such as generated code that no poka-yoke is meant for, change `scope` in the configuration file. [How to choose the files `pym` makes red rabbits from](choose-the-files.md) has the patterns and how to quote them.

## Run more processes at once

`pym` runs red rabbits through your poka-yokes in several processes at once. Without [`concurrency`](../reference/pym-config-kdl.md#concurrency), it starts one process for each processor of a computer with 4 or fewer, and one for each processor but one on a computer with more, so the default already uses the computer's processors. Set `concurrency` in these cases:

- **A CI machine that reports more processors than your job may use.** Set the count your job has:

  <!-- SPDX-SnippetBegin -->
  <!-- SPDX-License-Identifier: MIT-0 -->
  <!-- SPDX-SnippetCopyrightText: 2026 setdef -->
  ```kdl
  concurrency 4
  ```
  <!-- SPDX-SnippetEnd -->

- **A computer that you share with other work while `pym` runs.** Set a share of the processors, written as text:

  <!-- SPDX-SnippetBegin -->
  <!-- SPDX-License-Identifier: MIT-0 -->
  <!-- SPDX-SnippetCopyrightText: 2026 setdef -->
  ```kdl
  concurrency "50%"
  ```
  <!-- SPDX-SnippetEnd -->

More processes than processors don't make the verification shorter. The processes share the processors, so each red rabbit's poka-yokes take longer than they did in the green rabbit test, and a red rabbit slowed past its time limit gets the status [`Timeout`](../reference/glossary.md#timeout). `pym` then runs each such red rabbit through its poka-yokes again, with a longer time limit or alone, so it costs its whole time limit and a second run besides. When many red rabbits end with `Timeout`, lower `concurrency`, or see [How to set the time limits for red rabbits and the green rabbit test](set-time-limits.md).

If your poka-yokes share a database, a port, or a folder, more processes can make them fail for each other: see [How to give each process its own database, port, or files](keep-processes-apart.md). Where Ruby can't fork, as on Windows, `pym` starts each red rabbit's process fresh, and each red rabbit takes longer; [A red rabbit's process](../reference/processes.md#a-red-rabbits-process) has the details.

## Reuse the results that still hold

With [`incremental`](../reference/pym-config-kdl.md#incremental), `pym` stores each red rabbit's result in `reports/pym-incremental.json`, and in the next verification it reuses each result whose files, options, and Ruby haven't changed since. Turn it on in the configuration file:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
incremental #true
```
<!-- SPDX-SnippetEnd -->

In the first verification, `pym` runs every red rabbit through your poka-yokes, and says so:

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: no results are stored there yet.
```

In the next one, when nothing has changed, `pym` reuses every stored result, and says so in a line that starts with `Reusing the stored results of`, followed by the count of red rabbits and the time of the verification that stored their results.

Stored results cut the most where each change touches a few files out of many. They don't shorten the green rabbit test. For a CI build, the stored results have to be kept between its runs: [How to verify only what changed since the last verification](reuse-results.md) has the steps, and [About reusing stored results](../explanation/stored-results.md) explains when a stored result still holds. To run every red rabbit again and store new results, give `--force` ([`force`](../reference/pym-config-kdl.md#force)).

## Make the poka-yokes behind each red rabbit faster

`pym` runs each red rabbit only through its controls, the poka-yokes that ran the code it changes in the green rabbit test, and stops at the first poka-yoke that rejects it. So a red rabbit that your poka-yokes reject early costs little, and a red rabbit [falsely accepted](../reference/glossary.md#falselyaccepted) costs the most, since it runs through every one of its controls. A [countermeasure](../reference/glossary.md#countermeasure) for a [miss](../reference/glossary.md#miss) can make later verifications shorter too.

Two kinds of red rabbit run through many poka-yokes:

- **A red rabbit whose change is in code that many poka-yokes run,** such as a method that every poka-yoke of a class calls, or code that a slow integration or system poka-yoke runs. In the log, those poka-yokes have high counts. Make the slowest of them faster, or move the slow work (a database, a network call, a sleep) out of the poka-yokes that don't need it.
- **A [static red rabbit](../reference/glossary.md#static-red-rabbit),** whose change is in code that runs once when its file loads, such as a constant's value or a class body. `pym` runs it through every poka-yoke that accepted your unchanged code, so each one can take as long as the whole green rabbit test. The less of your code runs when its file loads, the fewer static red rabbits `pym` makes.

You can also leave poka-yokes out with [`minitest.test-files`](../reference/pym-config-kdl.md#minitesttest-files) or [`rspec.test-files`](../reference/pym-config-kdl.md#rspectest-files). That shortens the green rabbit test and every red rabbit they were a control of, but a red rabbit whose only controls you leave out gets [no controls](../reference/glossary.md#nocontrols), and one whose rejecting poka-yoke you leave out may be falsely accepted, so the miss rate can rise. Leave out only poka-yokes that run none of the code in scope. [How to choose the poka-yokes `pym` runs](choose-the-poka-yokes.md) has the patterns.

## End the verification after the green rabbit test

The green rabbit test alone already shows which red rabbits have no controls, and each of those is a miss whatever the others turn out to be. With [`green-rabbit-test-only`](../reference/pym-config-kdl.md#green-rabbit-test-only), `pym` runs your poka-yokes once, reports those red rabbits, and ends:

```sh
pym verify --green-rabbit-test-only
```

In Acme's shop, the log ends with the table and the [minimum miss rate](../reference/statuses-counts-and-miss-rates.md#minimum-miss-rate):

```text
------------|-------------|---------------|-----------|----------------|
            | % Miss rate |               |           |                |
File        |    at least | # no controls | # Pending | # CompileError |
------------|-------------|---------------|-----------|----------------|
All files   |       16.67 |            10 |        50 |              0 |
 coupon.rb  |       40.00 |            10 |        15 |              0 |
 invoice.rb |        0.00 |             0 |        35 |              0 |
------------|-------------|---------------|-----------|----------------|
Miss rate at least 16.67%: 10 red rabbits have no controls, and 50 haven't run through your poka-yokes.
```

A full verification can't give a lower miss rate, and it can give a higher one: here, 20.00%, because the poka-yokes falsely accept 2 of the other 50 red rabbits. So keep running a full verification, such as on your main branch or every night. [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md#run-the-green-rabbit-test-alone-on-a-branch) has a job that does both.

If you run your poka-yokes once more under a coverage tool to find code that none of them runs, this verification can take the place of that run. It doesn't measure line or branch coverage, though: code from which `pym` doesn't make a red rabbit isn't in the log.
