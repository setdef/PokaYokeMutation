# How to make a verification take less time

![Pym, the red rabbit, wearing goggles, holds a stopwatch in one paw and cranks a large clockwork with the other, while sheets of plans blow around.](../images/stopwatch.webp)

This guide is for a [verification](../reference/glossary.md#verification) that takes too long for your work at the keyboard, or for your CI build. Read where its time goes first, then take the change that fits:

- fewer files in [scope](../reference/glossary.md#scope), while you work on a few of them;
- more processes at once;
- on Windows, several [red rabbits](../reference/glossary.md#red-rabbit) in each process, which can change their statuses;
- stored results, reused while they still hold;
- faster [poka-yokes](../reference/glossary.md#poka-yoke) behind each red rabbit, or fewer;
- [static red rabbits](../reference/glossary.md#static-red-rabbit) ignored, which leaves them unchecked.

[About the steps of a verification](../explanation/inside-a-verification.md) explains why `pym` spends its time where it does.

## Read where the time goes

`pym` spends a verification's time in two places: the green rabbit test, and the red rabbits. Four parts of what `pym verify` writes show how much goes to each.

1. **The [green rabbit test](../reference/glossary.md#green-rabbit-test).** In every verification, before it runs any red rabbit through your poka-yokes, `pym` runs every poka-yoke once with your unchanged code. Its line starts with `In the green rabbit test,` and gives how many poka-yokes accepted your unchanged code, how long that took, and how many milliseconds of it went inside your poka-yokes and outside them. The times differ from one verification to the next, with the computer's load.

   Only fewer or faster poka-yokes cut this part. A narrower scope, stored results, and ignored static red rabbits don't, because `pym` runs the whole green rabbit test every time.

2. **The red rabbits.** The [`progress` reporter](../reference/reporters-and-logs.md#progress) shows the time elapsed, the time that `pym` expects the rest to take, and how many red rabbits have run through your poka-yokes. When standard error isn't a terminal, as in CI, `pym` writes that line at most once every 10 seconds. If the remaining time is much longer than the green rabbit test took, most of the time goes to the red rabbits, and each change below cuts it. The table at the end of the log gives each file's red rabbits by status, and each of them is one more process that runs your poka-yokes.

3. **The poka-yokes behind each red rabbit.** The clear-text log starts with every poka-yoke and the count of red rabbits it rejected or was a [control](../reference/glossary.md#controls) of. After the red rabbits' entries, it gives the average count of poka-yokes that each red rabbit ran through. In Acme's shop ([`docs/examples/shop/coupons/`](../examples/shop/coupons/README.md)), the log starts with:

   ```text
   All poka-yokes
     coupon_test.rb
       ✓ test_has_a_line_for_the_invoice (rejected 7)
       ✓ test_refuses_0_percent (rejected 4)
       ~ test_refuses_more_than_100_percent (control of 8)
       ~ test_takes_from_1_to_100_percent_off (control of 6)
       ✓ test_takes_its_percentage_off (rejected 4)
     invoice_test.rb
       ✓ test_coupon_comes_off_after_the_discount (rejected 23)
       ✓ test_discount_at_the_threshold (rejected 4)
       ✓ test_no_discount_below_the_threshold (rejected 4)
       ✓ test_not_overdue_on_the_day_it_is_due (rejected 4)
       ✓ test_overdue_after_the_day_it_is_due (rejected 2)
       ✓ test_subtotal_adds_each_line_item (rejected 1)
   ```

   and, after the entries:

   ```text
   Ran 1.52 poka-yokes per red rabbit on average.
   ```

   Many red rabbits run through a poka-yoke with a high count. If that poka-yoke is also slow, it is where the time goes.

4. **The static red rabbits.** A static red rabbit is in code that runs once, when its file loads, such as a constant's value or a class body. `pym` runs each one through every poka-yoke that accepted your unchanged code, in a process that loads your project again, so the static red rabbits can take more of the time than all the others together. The [JSON log](../reference/reporters-and-logs.md#json) has each red rabbit's `static`, its controls in `coveredBy`, and its time in `duration`. Add `json` to the reporters for one verification:

   ```sh
   pym verify --reporters clear-text,progress,html,json
   ```

   Then, in the project's root, add up the time of the static red rabbits:

   <!-- SPDX-SnippetBegin -->
   <!-- SPDX-License-Identifier: MIT-0 -->
   <!-- SPDX-SnippetCopyrightText: 2026 setdef -->
   ```sh
   ruby -rjson -e '
     red_rabbits = JSON.parse(File.read("reports/mutation/mutation.json"))["files"].values.flat_map { |file| file["mutants"] }
     time = ->(group) { group.sum { |red_rabbit| red_rabbit.fetch("duration", 0) } }
     static = red_rabbits.select { |red_rabbit| red_rabbit["static"] }
     only_while_loading = static.select { |red_rabbit| red_rabbit.fetch("coveredBy", []).empty? }
     puts "#{static.size} of #{red_rabbits.size} red rabbits are static: #{(100 * time[static] / time[red_rabbits]).round}% of the time."
     puts "#{only_while_loading.size} of them are in code that runs only while its file loads: #{(100 * time[only_while_loading] / time[red_rabbits]).round}% of the time."
   '
   ```
   <!-- SPDX-SnippetEnd -->

   For a log-summary program with 311 poka-yokes, it prints:

   ```text
   336 of 1874 red rabbits are static: 69% of the time.
   237 of them are in code that runs only while its file loads: 43% of the time.
   ```

   Each percentage is a share of the time that the red rabbits' processes took, added up, with the processes that ran at the same time counted separately. The second line counts the static red rabbits that [`ignore-static`](#ignore-the-static-red-rabbits) ignores. The code of the others also runs while a poka-yoke runs.

## Narrow the scope while you work

`pym` makes red rabbits from each file in scope, and runs each one through its controls. When you work on one file, verify that file alone with [`-s`](../reference/pym-command.md#flags-of-pym-verify), which takes the place of [`scope`](../reference/pym-config-kdl.md#scope) in your configuration file for this verification:

```sh
pym verify -s lib/invoice.rb
```

In Acme's shop, `pym` then makes 38 red rabbits from `lib/invoice.rb`, in place of 65 from both files, and the [miss rate](../reference/glossary.md#miss-rate) is that file's alone. Keep the whole scope for the verification your CI build runs, so that its miss rate covers all your code.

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

More processes than processors don't make the verification shorter. The processes share the processors, so each red rabbit's poka-yokes take longer than they did in the green rabbit test, and a red rabbit slowed past its time limit gets the status [`Timeout`](../reference/glossary.md#timeout). Each such red rabbit costs its whole time limit. `Timeout` is final and counts as [detected](../reference/glossary.md#detected), so a red rabbit that your poka-yokes would falsely accept when they run alone can count as detected, and the miss rate comes out lower than it is. When many red rabbits end with `Timeout`, lower `concurrency`, or see [How to set the time limits for red rabbits and the green rabbit test](set-time-limits.md).

If your poka-yokes share a database, a port, or a folder, more processes can make them fail for each other: see [How to give each process its own database, port, or files](keep-processes-apart.md). Where Ruby can't fork, as on Windows, `pym` starts each red rabbit's process fresh, and each red rabbit takes longer; [A red rabbit's process](../reference/processes.md#a-red-rabbits-process) has the details.

## Run several red rabbits in each process, on Windows

Where Ruby can't fork, as on Windows, each red rabbit's process loads your project before it runs the red rabbit's poka-yokes, so each red rabbit takes at least as long as your project takes to load. With [`max-test-runner-reuse`](../reference/pym-config-kdl.md#max-test-runner-reuse) above 1, `pym` runs up to that many red rabbits through your poka-yokes in each process, one after another, and spares a load for each red rabbit after a process's first:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
max-test-runner-reuse 10
```
<!-- SPDX-SnippetEnd -->

Or give `--max-test-runner-reuse 10` for one verification. On Linux and macOS, `pym` forks each process from one that has loaded your project, which takes milliseconds, so the option saves little time there.

**A process that runs several red rabbits can change their statuses.** Each red rabbit's poka-yokes start from what ran before them in the same process, such as a value that your code or a poka-yoke keeps in a class or in the environment. So a red rabbit can get another status than it gets in a process of its own, most often [`Rejected`](../reference/glossary.md#rejected) where it would be [falsely accepted](../reference/glossary.md#falselyaccepted), and the miss rate comes out lower than it is. And a red rabbit whose code runs more than 100 times as often as it did in the green rabbit test gets `Timeout`. Keep the default, 1, in the verification whose miss rate you go by, such as your CI build's.

## Reuse the results that still hold

With [`incremental`](../reference/pym-config-kdl.md#incremental), `pym` stores each red rabbit's result in `reports/pym-incremental.json`, and in the next verification it reuses the results that still hold. Turn it on in the configuration file:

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

Stored results cut the most while you work on your poka-yokes and leave the code in scope as it is. After a change to any file in scope, `pym` runs every red rabbit again. Stored results don't shorten the green rabbit test, and when you change only files of poka-yokes, `pym` still runs every static red rabbit again, because each one runs through every poka-yoke, the changed ones among them. For a CI build, the stored results have to be kept between its runs: [How to reuse the results of the last verification](reuse-results.md) has the steps, and [About reusing stored results](../explanation/stored-results.md) explains when a stored result still holds. To run every red rabbit again and store new results, give `--force` ([`force`](../reference/pym-config-kdl.md#force)).

## Make the poka-yokes behind each red rabbit faster

`pym` runs each red rabbit only through its controls, the poka-yokes that ran the code it changes in the green rabbit test, and stops at the first poka-yoke that rejects it. So a red rabbit that your poka-yokes reject early costs little, and a red rabbit falsely accepted costs the most, since it runs through every one of its controls. A [countermeasure](../reference/glossary.md#countermeasure) for a [miss](../reference/glossary.md#miss) can make later verifications shorter too.

Two kinds of red rabbit run through many poka-yokes:

- **A red rabbit whose change is in code that many poka-yokes run,** such as a method that every poka-yoke of a class calls, or code that a slow integration or system poka-yoke runs. In the log, those poka-yokes have high counts. Make the slowest of them faster, or move the slow work (a database, a network call, a sleep) out of the poka-yokes that don't need it.
- **A static red rabbit.** `pym` runs it through every poka-yoke that accepted your unchanged code, so each one can take as long as the whole green rabbit test. The less of your code runs when its file loads, the fewer static red rabbits `pym` makes.

You can also leave poka-yokes out with [`minitest.test-files`](../reference/pym-config-kdl.md#minitesttest-files) or [`rspec.test-files`](../reference/pym-config-kdl.md#rspectest-files). That shortens the green rabbit test and every red rabbit they were a control of, but a red rabbit whose only controls you leave out gets [no controls](../reference/glossary.md#nocontrols), and one whose rejecting poka-yoke you leave out may be falsely accepted, so the miss rate can rise. Leave out only poka-yokes that run none of the code in scope. [How to choose the poka-yokes `pym` runs](choose-the-poka-yokes.md) has the patterns.

## Ignore the static red rabbits

With [`ignore-static`](../reference/pym-config-kdl.md#ignore-static), `pym` gives each static red rabbit the status [`Ignored`](../reference/glossary.md#ignored) and doesn't run it through your poka-yokes. That cuts the time those red rabbits took, the share that the second line of the command in [Read where the time goes](#read-where-the-time-goes) prints. In the log, each one has this reason:

```text
This red rabbit is in code that runs once, when Ruby loads its file, and ignore-static is on, so pym doesn't run it through your poka-yokes.
```

Turn the option on for one verification with the flag:

```sh
pym verify --ignore-static
```

or for every verification in the configuration file:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
ignore-static #true
```
<!-- SPDX-SnippetEnd -->

To turn it off for one verification when the configuration file has `ignore-static #true`, give `--no-ignore-static`.

**An ignored red rabbit is unchecked.** Your poka-yokes never run with it in your code, so `pym` can't tell whether they would reject it, and it counts toward neither miss rate. A defect in a constant's value or a class body that your poka-yokes would miss doesn't show in the miss rate. Ignore static red rabbits where you accept that, such as in the verifications you run at the keyboard, and keep the option off in the verification whose miss rate you go by, such as your CI build's.

A static red rabbit whose code also runs while a poka-yoke runs, such as a method that a class body calls and a poka-yoke calls again, isn't `Ignored`. With `ignore-static`, `pym` runs it through its controls alone, as it runs a red rabbit that isn't static, in a process that loaded your project with the red rabbit off. So only its change to what the code does while a poka-yoke runs takes effect, and what the code did while its file loaded stays as in your unchanged code. A poka-yoke that would reject the red rabbit only for its effect while the file loaded accepts it, so such a red rabbit can be falsely accepted with the option on and rejected with it off. In the JSON log, it has `"static": false` with the option on.

`ignore-static` is one of the options that stored results rest on. With `incremental`, the first verification after you turn it on or off runs every red rabbit through your poka-yokes, and `pym` keeps the results of the other setting beside the new ones, as [About reusing stored results](../explanation/stored-results.md#results-that-outlast-one-verification) describes.
