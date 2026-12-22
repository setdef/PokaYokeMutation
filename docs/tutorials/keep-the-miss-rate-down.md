# Keep the miss rate down as the code changes

![Pym, the red rabbit, hauls on the lever of a machine as crates ride a conveyor belt beside it. The needle of the gauge on top points to the green zone, short of the yellow and the red.](../images/steady-needle.webp)

In this tutorial, we make a series of commits to Acme's shop. Along the way, we set the team's [zones](../reference/glossary.md#zone) and its [`andon`](../reference/pym-config-kdl.md#andon), watch `pym` pull the [andon](../reference/glossary.md#andon) cord after we commit code that no [poka-yoke](../reference/glossary.md#poka-yoke) runs, answer the pull, and have `pym` reuse, in later [verifications](../reference/glossary.md#verification), the results that it stored in earlier ones.

This tutorial builds on [Find the defects your poka-yokes miss](find-what-your-poka-yokes-miss.md) and [Answer every kind of miss](answer-every-kind-of-miss.md). It uses the `pym` you installed there, and the clear-text log you learned to read there. If you get stuck, ask on the forum, at <https://forum.setdef.com/c/pym/16>.

## Start from Acme's shop

You also need Git and a terminal. Copy the folder [`docs/examples/shop/changes/`](../examples/shop/changes/README.md) of **Poka-Yoke Mutation**'s repository to a folder of your own, and open a terminal in your copy. It holds Acme's shop:

- `lib/invoice.rb`, the `Invoice` class, with line items, a subtotal, a discount once the subtotal reaches $100, a total, and whether the invoice is overdue on a given day;
- `test/invoice_test.rb`, its poka-yokes, which [reject](../reference/glossary.md#rejected) every [red rabbit](../reference/glossary.md#red-rabbit) that `pym` makes from `lib/invoice.rb`;
- `.config/pym/config.kdl`, the [configuration file](../reference/pym-config-kdl.md);
- `.gitignore`, which lists the `reports/` folder that `pym` writes, so that Git leaves it out of your commits.

A team's code changes one commit at a time, so let's make the folder a Git repository and commit what it holds:

```sh
git init
git add .
git commit -m "Start Acme's shop"
```

Git prints a summary of the first commit.

## Set the team's zones and andon

`pym` shows each [miss rate](../reference/glossary.md#miss-rate) in a zone: green, yellow, or red. [`zone.yellow`](../reference/pym-config-kdl.md#zoneyellow) and [`zone.red`](../reference/pym-config-kdl.md#zonered) are the miss rates over which the yellow and the red zones start, and `andon` is the miss rate over which `pym` pulls the andon cord. These values are the team's decision about how much risk to accept; [About the zones and the andon cord](../explanation/zones-and-the-andon-cord.md) discusses how to choose them. Acme's team aims for a miss rate of 5% or less, looks closer once it is over 5%, and calls for help once it is over 10%.

Open `.config/pym/config.kdl` in your editor, and make it say this:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```kdl
// .config/pym/config.kdl
test-runner minitest
reporters clear-text progress html
zone {
    yellow 5
    red 10
}
andon 10
```

<!-- SPDX-SnippetEnd -->

Now verify the poka-yokes, as you did in the first tutorial:

```sh
pym verify
```

The [log](../reference/glossary.md#error-proofing-verification-log) ends with the miss-rate table and the miss rate:

```text
------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
            |        % Miss rate |            |           |                    |               |                |                |
File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files   |  0.00 |       0.00 |         36 |         0 |                  0 |             0 |              0 |              0 |
 invoice.rb |  0.00 |       0.00 |         36 |         0 |                  0 |             0 |              0 |              0 |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 0.00%, in the green zone.
```

Notice that the miss rate is 0%, in the green zone, and that `pym` didn't print a line about the andon cord. Commit the configuration:

```sh
git add .
git commit -m "Set the team's zones and andon"
```

## Stand in for a CI job

On a team, a CI service runs `pym verify` on each commit and fails the build when `pym` pulls the andon cord, which `pym` does by exiting with status 1. In this tutorial a script stands in for the CI job, so that you can take every step on your computer, without a CI service. [How to fail your CI build when `pym` pulls the andon cord](../how-to/fail-the-ci-build.md) has the job for a hosted CI service.

Make a folder `bin`, and in it a file `ci` with this Ruby:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```ruby
# bin/ci

# Stands in for a CI job: runs pym verify, and fails the build when pym pulls
# the andon cord.
system("pym", "verify")
case Process.last_status.exitstatus
when 0 then puts("CI: the build passes.")
when 1 then abort("CI: the build fails, because pym pulled the andon cord.")
else abort("CI: the job is broken, because pym couldn't finish the verification.")
end
```

<!-- SPDX-SnippetEnd -->

The script runs `pym verify`, and then reads its exit status. On 0, the script passes the build; on 1, it fails the build; and on any other status, it reports a broken job rather than a [miss](../reference/glossary.md#miss), because `pym` couldn't finish the verification. Run it:

```sh
ruby bin/ci
```

After the log that `pym` prints, the script passes the build:

```text
Miss rate 0.00%, in the green zone.
CI: the build passes.
```

Commit the script:

```sh
git add .
git commit -m "Verify the poka-yokes in CI"
```

## Let a miss in

Acme's shop now charges a late fee of $5 on an invoice that is overdue. Open `lib/invoice.rb`, and add the method `late_fee` after `overdue?`. This change is shown the way Git shows one: the lines that start with `+` are the ones to add, without the `+`, and the lines that start with a space are already in the file, around the place to add them:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
--- lib/invoice.rb
+++ lib/invoice.rb
   def overdue?(day)
     day > due_on
   end
+
+  # The late fee on +day+: $5 once the invoice is overdue, and 0 before.
+  def late_fee(day)
+    overdue?(day) ? 5_00 : 0
+  end
 end
```

<!-- SPDX-SnippetEnd -->

We added the late fee and no poka-yoke for it, as a busy team sometimes does. Commit the change:

```sh
git add .
git commit -m "Charge a late fee"
```

Before you run the CI script, predict what happens. No poka-yoke calls `late_fee`, so what status will the red rabbits that `pym` makes from it get, and is the miss rate still under 10%? Now run it:

```sh
ruby bin/ci
```

After the line about the [green rabbit test](../reference/glossary.md#green-rabbit-test), `pym` prints its log, then a line that says it pulled the andon cord, and the script fails the build:

```text
All poka-yokes/invoice_test.rb
  ✓ test_a_subtotal_at_the_threshold_gets_ten_percent_off (rejected 24)
  ✓ test_a_subtotal_below_the_threshold_gets_no_discount (rejected 4)
  ✓ test_an_invoice_is_not_overdue_on_the_day_it_is_due (rejected 5)
  ✓ test_an_invoice_is_overdue_the_day_after_it_is_due (rejected 2)
  ~ test_an_invoice_without_items_has_a_subtotal_of_zero (control of 3)
  ~ test_the_discount_is_ten_percent_of_the_subtotal (control of 20)
  ✓ test_the_subtotal_adds_each_price_times_its_quantity (rejected 1)

[NoControls] BlockStatement
lib/invoice.rb:53:5
-       overdue?(day) ? 5_00 : 0
+       nil

[NoControls] BlockStatement
lib/invoice.rb:53:21
-       overdue?(day) ? 5_00 : 0
+       overdue?(day) ? nil : 0

[NoControls] BlockStatement
lib/invoice.rb:53:28
-       overdue?(day) ? 5_00 : 0
+       overdue?(day) ? 5_00 : nil

[NoControls] ConditionalExpression
lib/invoice.rb:53:5
-       overdue?(day) ? 5_00 : 0
+       true ? 5_00 : 0

[NoControls] ConditionalExpression
lib/invoice.rb:53:5
-       overdue?(day) ? 5_00 : 0
+       false ? 5_00 : 0

[NoControls] NumberLiteral
lib/invoice.rb:53:21
-       overdue?(day) ? 5_00 : 0
+       overdue?(day) ? 0 : 0

[NoControls] NumberLiteral
lib/invoice.rb:53:28
-       overdue?(day) ? 5_00 : 0
+       overdue?(day) ? 5_00 : 1

Ran 1.09 poka-yokes per red rabbit on average.
------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
            |        % Miss rate |            |           |                    |               |                |                |
File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files   | 16.28 |       0.00 |         36 |         0 |                  0 |             7 |              0 |              0 |
 invoice.rb | 16.28 |       0.00 |         36 |         0 |                  0 |             7 |              0 |              0 |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 16.28%, in the red zone.

Andon cord pulled: the miss rate, 16.28%, is over 10% (andon).
CI: the build fails, because pym pulled the andon cord.
```

`pym` made seven red rabbits from the line of `late_fee`, and each has the status [`NoControls`](../reference/glossary.md#nocontrols): no poka-yoke ran that line, so none could reject them. They are 7 of the 43 red rabbits in the miss rate, which makes it 16.28%, over the `andon` of 10. So `pym` pulled the andon cord: it printed the line `Andon cord pulled` and exited with status 1, and the script failed the build.

A pull of the cord is a call for help, and your commit stays where it is. Whoever answers the failed build decides what to do next. Here, we answer it with a [countermeasure](../reference/glossary.md#countermeasure).

## Answer the pull with a countermeasure

For a red rabbit with no [controls](../reference/glossary.md#controls), the countermeasure is to implement a poka-yoke that runs its line. Make a file `test/late_fee_test.rb` with two poka-yokes, one for each side of the due day:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```ruby
# test/late_fee_test.rb

require "date"
require "invoice"
require "minitest/autorun"

# The poka-yokes of an invoice's late fee.
class LateFeeTest < Minitest::Test
  # An invoice due on the last day of 2026.
  def invoice
    Invoice.new(due_on: Date.new(2026, 12, 31))
  end

  # The day after the due day, the fee is $5.
  def test_an_overdue_invoice_has_a_late_fee_of_five_dollars
    assert_equal(5_00, invoice.late_fee(Date.new(2027, 1, 1)))
  end

  # On the due day itself, there is no fee.
  def test_an_invoice_that_is_not_overdue_has_no_late_fee
    assert_equal(0, invoice.late_fee(Date.new(2026, 12, 31)))
  end
end
```

<!-- SPDX-SnippetEnd -->

Run the CI script again:

```sh
ruby bin/ci
```

```text
Miss rate 0.00%, in the green zone.
CI: the build passes.
```

Your new poka-yokes rejected the seven red rabbits, the miss rate is back to 0%, and the build passes. Commit the countermeasure:

```sh
git add .
git commit -m "Implement the poka-yokes of the late fee"
```

## Reuse the stored results

In each verification so far, `pym` ran every red rabbit through your poka-yokes, even those of code that no commit changed. With [`incremental`](../reference/pym-config-kdl.md#incremental) on, `pym` stores each red rabbit's result, and in a later verification reuses the results that still hold. Add `incremental #true` to the end of `.config/pym/config.kdl`, so that it says this:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```kdl
// .config/pym/config.kdl
test-runner minitest
reporters clear-text progress html
zone {
    yellow 5
    red 10
}
andon 10
incremental #true
```

<!-- SPDX-SnippetEnd -->

Run a verification:

```sh
pym verify
```

The second line of the log says that no results are stored yet, so `pym` runs every red rabbit through your poka-yokes and stores the results:

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: no results are stored there yet.
```

Now run a verification again, without changing anything:

```sh
pym verify
```

```text
Reusing the stored results of 43 red rabbits from the verification of 2026-12-19 21:32:46 UTC: none of the files, options, or Ruby that they rest on has changed.
```

This time `pym` reused the stored results of all 43 red rabbits, and didn't run any of them through your poka-yokes. In your log, the date and time are those of your first verification with `incremental` on. The log and the miss rate are the same as before, because nothing they rest on has changed. [About reusing stored results](../explanation/stored-results.md) discusses when a stored result still holds. Commit the configuration:

```sh
git add .
git commit -m "Reuse the stored results"
```

## Change a file of poka-yokes

It is normal to find this step harder to follow than the ones before it: which red rabbits `pym` runs through your poka-yokes again depends on which of them the changed poka-yokes reach, which the log doesn't list one by one.

Add a third poka-yoke to `test/late_fee_test.rb`, for an invoice that was paid well before its due day:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
--- test/late_fee_test.rb
+++ test/late_fee_test.rb
   def test_an_invoice_that_is_not_overdue_has_no_late_fee
     assert_equal(0, invoice.late_fee(Date.new(2026, 12, 31)))
   end
+
+  # A month before the due day, there is no fee either.
+  def test_an_invoice_paid_early_has_no_late_fee
+    assert_equal(0, invoice.late_fee(Date.new(2026, 12, 1)))
+  end
 end
```

<!-- SPDX-SnippetEnd -->

Run a verification:

```sh
pym verify
```

```text
Reusing the stored results of 22 red rabbits from the verification of 2026-12-19 21:32:46 UTC, running 21 red rabbits through your poka-yokes, and storing the results in reports/pym-incremental.json: only files of poka-yokes changed since the verification of 2026-12-19 21:32:46 UTC.
```

Only a file of poka-yokes changed, so `pym` ran 21 red rabbits through your poka-yokes: those that the poka-yokes of `test/late_fee_test.rb` reach, such as the red rabbits of `late_fee` and of `overdue?`, which `late_fee` calls, and the [static red rabbits](../reference/glossary.md#static-red-rabbit), whose code runs once, when its file loads. For the other 22, such as the red rabbits of `discount`, which no poka-yoke of `test/late_fee_test.rb` calls, `pym` reused the stored results. Commit the change:

```sh
git add .
git commit -m "Check the late fee of an invoice paid early"
```

## Run every red rabbit again

Sometimes you want `pym` to run every red rabbit through your poka-yokes again, such as when you suspect that something outside the project changed what your poka-yokes do. Give the flag `--force`, which turns on [`force`](../reference/pym-config-kdl.md#force):

```sh
pym verify --force
```

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: force is true.
```

`pym` ran every red rabbit through your poka-yokes again, and stored the new results in place of the old ones.

You can now keep a project's miss rate down as its code changes: set the team's zones and andon, fail a build when `pym` pulls the andon cord, answer the pull with a countermeasure, and have `pym` reuse the results that still hold. In the next tutorial, [See red rabbits while you write poka-yokes](see-red-rabbits-while-you-write.md), we write a poka-yoke while the editor shows its red rabbits.
