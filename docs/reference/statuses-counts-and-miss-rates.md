# Statuses, counts, and miss rates

![Pym, the red rabbit, scoops green marbles onto one pan of a balance, opposite a pan of red marbles, beside an abacus and three glass tubes filled green, yellow, and red.](../images/balance-and-tubes.webp)

This page of the **Poka-Yoke Mutation** documentation has the rules by which [`pym`](pym-command.md) gives each [red rabbit](glossary.md#red-rabbit) its status, counts the statuses, computes the two miss rates from the counts, shows each miss rate in a zone, and pulls the [andon](glossary.md#andon) cord. The [Glossary](glossary.md) defines each term.

## The example on this page

The examples come from one [verification](glossary.md#verification) of Acme's shop in [`docs/examples/shop/first/`](../examples/shop/first/), with the `clear-text` reporter and the default zones. `lib/invoice.rb` defines `Invoice`, whose `discount` compares `subtotal >= DISCOUNT_THRESHOLD`. `test/invoice_test.rb` holds three [poka-yokes](glossary.md#poka-yoke): they check the subtotal, and the total of a subtotal of $99.99 and of $200. None of them checks the total of a subtotal of exactly $100, the threshold, and none calls `overdue?`. `pym` made 28 red rabbits from `lib/invoice.rb`, and ended the verification with this table and line:

```text
------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
            |        % Miss rate |            |           |                    |               |                |                |
File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files   | 21.43 |       4.35 |         22 |         0 |                  1 |             5 |              0 |              0 |
 invoice.rb | 21.43 |       4.35 |         22 |         0 |                  1 |             5 |              0 |              0 |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 21.43%, in the yellow zone.
```

[Reporters and their logs](reporters-and-logs.md) describes each part of the clear-text log and the other logs.

## Statuses

Each red rabbit has one status. `pym` gives some red rabbits their final status before it runs any red rabbit through your poka-yokes, and the rest from what happens when it does.

In the JSON log and the HTML log, `pym` writes each status as the value that the schema of Stryker's tools has for it, and each status's entry here gives that value; [Reporters and their logs](reporters-and-logs.md#json) has the schema.

### `Pending`

**Definition.** A red rabbit that `pym` hasn't run through your poka-yokes yet.

**The rule.** Each red rabbit that `pym` will run through your poka-yokes is `Pending` from the end of the [green rabbit test](glossary.md#green-rabbit-test) until it gets a final status. A red rabbit that gets its final status before any red rabbit runs (`Ignored`, `CompileError`, or `NoControls`) is never `Pending`. With [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only), `pym` ends the verification before it runs a red rabbit, so each of them is still `Pending` at the end.

**Where it shows.** In the [live HTML log](reporters-and-logs.md#the-live-html-log), while the verification goes on, and, with `green-rabbit-test-only`, in the clear-text log's `# Pending` column. `pym` writes every other log once each red rabbit has its final status.

**Counts.** Not counted in either miss rate. The [minimum miss rate](#minimum-miss-rate) counts it as detected.

### `Ignored`

**Definition.** A red rabbit that `pym` makes and lists, and doesn't run through your poka-yokes.

**The rule.** `pym` gives a red rabbit `Ignored`, with a reason, in each of these cases:

- A [deviation permit](glossary.md#deviation-permit) comment covers it. The reason is the one written in the comment, or `Ignored under a deviation permit comment that doesn't have a reason.` [Deviation permit comments](deviation-permit-comments.md) has the grammar.
- The [`permit`](pym-config-kdl.md#permit) option lists the name of its language construct. The reason is `Ignored under a deviation permit: the permit option lists "NAME".`
- Its file loaded before `pym` could build its red rabbits into it, as when Bundler loads the file while it sets up the project's bundle.
- `pym` can't build the red rabbit into your code: it can't put a switch at that place, or the change can't be written on one line.

**Where it shows.** The JSON log and the HTML log list it as `Ignored`, with its reason in `statusReason`. The clear-text log's table has no column for it.

**Counts.** Not counted: an `Ignored` red rabbit is in neither miss rate.

### `CompileError`

**Definition.** A red rabbit whose code doesn't parse as Ruby.

**The rule.** Before it builds the red rabbits into your code, `pym` parses each red rabbit's change in its file. A red rabbit whose code doesn't parse gets `CompileError`, and `pym` doesn't run it through your poka-yokes.

**Where it shows.** The clear-text log's `# CompileError` column; the JSON log and the HTML log, as `CompileError`.

**Counts.** Not counted: a red rabbit with `CompileError` is in neither miss rate, because no poka-yoke ran with it. [How to deal with red rabbits with RuntimeError or CompileError](../how-to/fix-red-rabbits-with-errors.md) has what to do.

### `NoControls`

**Definition.** A red rabbit with no [controls](glossary.md#controls): no poka-yoke that accepted your unchanged code in the green rabbit test ran the code that the red rabbit changes.

**The rule.** In the green rabbit test, `pym` records which poka-yokes run the code at each red rabbit's place. A red rabbit whose code no poka-yoke ran, or only poka-yokes that were skipped, gets `NoControls`, and `pym` doesn't run it through your poka-yokes, since none of them could reject it.

A [static red rabbit](glossary.md#static-red-rabbit) is the exception: `pym` runs it through every poka-yoke that accepted your unchanged code, so it gets `NoControls` only when no poka-yoke did.

**Where it shows.** In the clear-text log, `pym` lists it under its file as a miss, with `[NoControls]`, its language construct, its place, and its change, and counts it in the `# no controls` column. In the JSON log and the HTML log, `pym` writes it as `NoCoverage`. One of the five in the example:

```text
[NoControls] EqualityOperator
lib/invoice.rb:41:5
-       today > @due_on
+       today >= @due_on
```

**Counts.** Missed.

### `Rejected`

**Definition.** A red rabbit that one of its poka-yokes failed with, while the red rabbit was in your code.

**The rule.** `pym` runs each red rabbit that isn't `Ignored`, `CompileError`, or `NoControls` through its poka-yokes, in a separate process: its controls, or, for a static red rabbit, every poka-yoke that accepted your unchanged code. If any of them fails, the red rabbit is `Rejected`, whatever the process does after that failure: crashes, exits with an error, or runs past its time limit. The first poka-yoke that failed is the one that rejected it.

**Where it shows.** The clear-text log's `# rejected` column, and, beside each poka-yoke in the log's tree, the number of red rabbits it rejected. In the JSON log and the HTML log, `pym` writes it as `Killed`, with the poka-yoke that rejected it in `killedBy` and its failure message in `statusReason`. `pym` doesn't count it on the progress line.

**Counts.** Detected.

### `Timeout`

**Definition.** A red rabbit whose poka-yokes ran past its time limit, with no poka-yoke failing first.

**The rule.** Each red rabbit has a time limit, from the time its poka-yokes took in the green rabbit test, [`timeout-factor`](pym-config-kdl.md#timeout-factor), and [`timeout-ms`](pym-config-kdl.md#timeout-ms); the `timeout-ms` entry has the formula. The limit starts when the red rabbit's first poka-yoke starts, and the red rabbit gets `Timeout` when the limit passes before any of its poka-yokes failed. Until its first poka-yoke starts, the red rabbit's process has 300 seconds instead; see [`RuntimeError`](#runtimeerror).

`pym` doesn't keep a first `Timeout`. Later in the verification, it runs each red rabbit that timed out through its poka-yokes again. It first measures how much slower your unchanged code runs in as many processes at once as [`concurrency`](pym-config-kdl.md#concurrency) allows, then runs those red rabbits beside one another, with each time limit multiplied by that slowdown. When it can't measure a slowdown, it runs them one at a time. The status from that second run is the red rabbit's.

**Where it shows.** The clear-text log's `# Timeout` column, and the progress line's count `with Timeout`. In the JSON log and the HTML log, `pym` writes it as `Timeout`, with the reason `Timeout of N ms exceeded.`

**Counts.** Detected: with that defect in your code, your poka-yokes wouldn't finish in CI. [About the steps of a verification](../explanation/inside-a-verification.md) has why.

### `FalselyAccepted`

**Definition.** A red rabbit that every one of its poka-yokes ran with to a result, without one failing.

**The rule.** A red rabbit is `FalselyAccepted` when its process ends cleanly, after a result from every poka-yoke `pym` ran it through, none of them a failure.

**Where it shows.** In the clear-text log, `pym` lists it under its file as a miss, with `[FalselyAccepted]`, its language construct, its place, its change, and its controls: the first three by name, and how many more. For a static red rabbit, the last line says instead that `pym` ran it through every poka-yoke. `pym` counts it in the `# falsely accepted` column, and on the progress line as `falsely accepted`. In the JSON log and the HTML log, `pym` writes it as `Survived`. The one in the example:

```text
[FalselyAccepted] EqualityOperator
lib/invoice.rb:31:6
-       (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
+       (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
Controls:
    test_no_discount_below_the_threshold
    test_ten_percent_off_from_the_threshold
```

**Counts.** Missed.

### `RuntimeError`

**Definition.** A red rabbit whose poka-yokes ended in an error, rather than in a result for each poka-yoke.

**The rule.** A red rabbit gets `RuntimeError` when none of its poka-yokes failed and none ran past the time limit, and yet `pym` can't tell whether its poka-yokes accept it:

- Its process ended before every poka-yoke finished: it crashed, exited, or was ended by a signal.
- Its process ended uncleanly after the last poka-yoke finished.
- No poka-yoke started in its process within 300 seconds.

The reason says which, with how many of its controls finished, the poka-yoke that was running, and the end of the process's standard error.

**Where it shows.** The clear-text log's `# RuntimeError` column; the JSON log and the HTML log, as `RuntimeError`, with the reason in `statusReason`.

**Counts.** Not counted: a red rabbit with `RuntimeError` is in neither miss rate. [How to deal with red rabbits with RuntimeError or CompileError](../how-to/fix-red-rabbits-with-errors.md) has what to do.

## Counts

Each final status falls into one of three counts:

| Count | Statuses |
| - | - |
| Detected | `Rejected`, `Timeout` |
| Missed | `FalselyAccepted`, `NoControls` |
| Not counted | `Ignored`, `CompileError`, `RuntimeError` |

Detected and missed red rabbits are the ones that could be missed. Both miss rates are the same with or without a red rabbit that isn't counted. In the example, 22 red rabbits were detected (22 rejected, none with `Timeout`), 6 were missed (1 falsely accepted, 5 with no controls), and none was left out.

## Miss rates

`pym` computes each miss rate for the whole verification, for each folder, and for each file, from the red rabbits counted in it.

### Miss rate

**Definition.** The share of the red rabbits that could be missed that your poka-yokes missed, as a percentage. Lower is better.

**The rule.**

```text
miss rate = 100 × missed ÷ (detected + missed)
```

**Where it shows.** The clear-text table's `total` column, for every file and folder and for `All files`, and the line after the table, for the whole verification. The JSON log doesn't contain a miss rate: it contains each red rabbit's status, from which Stryker's tools compute a mutation score, which is 100 minus the miss rate. [Reporters and their logs](reporters-and-logs.md) has the details.

**Example.** 100 × 6 ÷ (22 + 6) = 21.428…, shown as `21.43`.

### Miss rate based on controlled red rabbits

**Definition.** The share of the red rabbits with controls that could be missed that your poka-yokes falsely accepted, as a percentage. It leaves out the red rabbits with no controls, so it shows how well the poka-yokes that run your code detect defects.

**The rule.**

```text
miss rate based on controlled red rabbits = 100 × falsely accepted ÷ (detected + falsely accepted)
```

When red rabbits could be missed and none of them was detected or falsely accepted, every one of them has no controls, and the formula is 0 ÷ 0. Then the miss rate based on controlled red rabbits is the miss rate: 100%.

**Where it shows.** The clear-text table's `controlled` column. `pym` doesn't compare it with `andon`.

**Example.** 100 × 1 ÷ (22 + 1) = 4.3478…, shown as `4.35`. By the rule, a file whose two red rabbits both have no controls has a miss rate of 100% and a miss rate based on controlled red rabbits of 100%.

### Minimum miss rate

**Definition.** The lowest miss rate that a full verification of the same code can give, as a percentage. `pym` gives it in place of the miss rate with [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only), where it runs the [green rabbit test](glossary.md#green-rabbit-test) and doesn't run a red rabbit through your poka-yokes.

**The rule.**

```text
minimum miss rate = 100 × no controls ÷ (no controls + pending)
```

The red rabbits with no controls are missed, whatever the pending ones turn out to be. Each pending red rabbit that your poka-yokes detect keeps the miss rate at the minimum, each one falsely accepted raises it, and each one that ends with `RuntimeError` leaves the count, which raises it too when a red rabbit has no controls.

When `pym` doesn't find a red rabbit that is pending or has no controls, the minimum miss rate is n/a.

**Where it shows.** In the clear-text table's `at least` column, for every file and folder and for `All files`, and in the line after the table. `pym` doesn't show a zone for it, because a full verification can give a miss rate in a higher zone.

**Example.** With `--green-rabbit-test-only`, `pym` ends the verification of the example with this table and line:

```text
------------|-------------|---------------|-----------|----------------|
            | % Miss rate |               |           |                |
File        |    at least | # no controls | # Pending | # CompileError |
------------|-------------|---------------|-----------|----------------|
All files   |       17.86 |             5 |        23 |              0 |
 invoice.rb |       17.86 |             5 |        23 |              0 |
------------|-------------|---------------|-----------|----------------|
Miss rate at least 17.86%: 5 red rabbits have no controls, and 23 haven't run through your poka-yokes.
```

100 × 5 ÷ (5 + 23) = 17.857…, shown as `17.86`. The full verification's miss rate, 21.43%, is higher, because your poka-yokes falsely accepted one of the 23.

### A miss rate of n/a

**Definition.** A miss rate where no red rabbit could be missed: none was detected or missed, because every red rabbit was ignored or had `CompileError` or `RuntimeError`, or because there were none.

**The rule.** When detected + missed is 0, both miss rates are n/a. A miss rate of n/a is in no zone, and `pym` doesn't pull the andon cord for it.

**Where it shows.** `n/a` in the clear-text table, in gray, and this line after the table:

```text
Miss rate n/a: 0 red rabbits detected or missed.
```

### Rounding and comparison

`pym` shows a miss rate in the logs with two decimals, rounded half up: 21.428… is `21.43`. It compares the exact fraction, not the shown number, with the zones and with `andon`. For example, 1 missed of 3 is 33.333…%, shown as `33.33`, and it is over an `andon` of `33.33`.

## Zones

**Definition.** The [zone](glossary.md#zone), green, yellow, or red, in which `pym` shows a miss rate, from [`zone.yellow`](pym-config-kdl.md#zoneyellow) (default 20) and [`zone.red`](pym-config-kdl.md#zonered) (default 40).

**The rule.** Each comparison is exact, and a miss rate equal to a value is below the zone that the value starts:

| Miss rate | Zone |
| - | - |
| At or below `zone.yellow` | Green |
| Over `zone.yellow`, at or below `zone.red` | Yellow |
| Over `zone.red` | Red |
| n/a | None |

**Where it shows.** In the clear-text table, `pym` colors each miss rate, of both kinds, for each file and folder, by its zone, and grays n/a. In the line after the table, it prints the zone of the whole verification's miss rate in words, so the zone shows even when `pym` writes without color: `Miss rate 21.43%, in the yellow zone.` In the JSON log, `pym` writes the zones as Stryker's thresholds, 100 minus each value; [Reporters and their logs](reporters-and-logs.md#json) has the details.

**Example.** With the defaults, 21.43 is over 20 and at or below 40, so the whole verification's miss rate is in the yellow zone, and 4.35 is at or below 20, in the green zone.

[About the zones and the andon cord](../explanation/zones-and-the-andon-cord.md) is about choosing the values.

## Pulling the andon cord

**Definition.** `pym` pulls the andon cord by ending the verification with exit status 1.

**The rule.** `pym` pulls the cord when the whole verification's miss rate is over [`andon`](pym-config-kdl.md#andon). It compares the miss rate alone, never the miss rate based on controlled red rabbits or a file's or folder's miss rate. It doesn't pull the cord:

- when `andon` is none, its default;
- when the miss rate is at or below `andon`;
- when the miss rate is n/a.

With [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only), `pym` compares the [minimum miss rate](#minimum-miss-rate) with `andon` in the same way. When the minimum is over `andon`, a full verification of the same code would pull the cord too. Without a pull, the miss rate isn't over `andon` so far, which isn't a pass.

When `pym` finishes a verification without a pull, it exits with status 0. [The `pym` command](pym-command.md#exit-statuses-of-pym-verify) lists every exit status.

**Where it shows.** After the logs, `pym` writes this line to standard error, and exits with status 1:

```text
Andon cord pulled: the miss rate, 21.43%, is over 20% (andon).
```

With `green-rabbit-test-only`, the line says "at least":

```text
Andon cord pulled: the miss rate, at least 17.86%, is over 15% (andon).
```

**Example.** When `pym` verifies the example again with `--andon 20`, it pulls the cord, because 21.43 is over 20. With `--andon 25`, or with `andon` left out, it exits with status 0.
