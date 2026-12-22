# Find the defects your poka-yokes miss

![Pym, the red rabbit, peers through a magnifying glass at a trail of glinting rubies, curly braces, and angle brackets.](../images/magnifying-glass.webp)

In this tutorial we verify the poka-yokes of Acme's shop, find the red rabbits they miss, and strengthen them until the miss rate is in the green zone. Along the way we install `pym`, write its configuration file, read its log in a terminal and in a browser, and see `pym` pull the andon cord.

You need Ruby 4.0 or later, with Bundler, and Git. The commands are for a shell such as bash or zsh. If you get stuck at any step, ask on the [Poka-Yoke Mutation forum](https://forum.setdef.com/c/pym/16), and say which step you were on and what your terminal printed.

## Start from Acme's shop

Acme's shop is a Ruby library with one class, `Invoice`, and a few automated tests. In **Poka-Yoke Mutation**, each of your automated tests is a [poka-yoke](../reference/glossary.md#poka-yoke): a check that should reject code with a [defect](../reference/glossary.md#defect).

Copy the shop's starting folder out of Poka-Yoke Mutation's repository, install its gems, and run its poka-yokes:

```sh
git clone https://github.com/setdef/PokaYokeMutation.git
cp -R PokaYokeMutation/docs/examples/shop/first shop
cd shop
bundle install
bundle exec rake test
```

Minitest runs three poka-yokes, and all three pass:

```text
3 runs, 3 assertions, 0 failures, 0 errors, 0 skips
```

Here is the code they check, in `lib/invoice.rb`. Each amount is in cents, so `100_00` is $100:

```ruby
# lib/invoice.rb
# frozen_string_literal: true

# An invoice of Acme's shop. Each amount is in cents.
class Invoice
  DISCOUNT_THRESHOLD = 100_00
  DISCOUNT_PERCENT = 10
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT)

  # An invoice with no line items, due on the day +due_on+.
  def initialize(due_on:)
    @due_on = due_on
    @items = []
  end

  # Adds a line item of +quantity+ at +price+ each.
  def add(price, quantity: 1)
    @items << [price, quantity]
  end

  # The sum of each line item's price times its quantity.
  def subtotal
    @items.sum { |price, quantity| price * quantity }
  end

  # Ten percent of the subtotal once the subtotal reaches $100, and 0 below it.
  def discount
    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
  end

  # The subtotal less the discount.
  def total
    subtotal - discount
  end

  # Whether +today+ is past the day the invoice is due.
  def overdue?(today)
    today > @due_on
  end
end
```

Open `test/invoice_test.rb`. Its three poka-yokes check that:

- `test_subtotal_adds_each_price_times_its_quantity`: two items at $25 and one at $10 come to $60.
- `test_no_discount_below_the_threshold`: an invoice of $99.99 comes to $99.99.
- `test_ten_percent_off_from_the_threshold`: an invoice of $200 comes to $180.

Every poka-yoke passes. Passing poka-yokes show that the code does what they check. They can't show which defects they would let through, and `pym` can.

## Install pym

Each release of `pym` has one file for each kind of computer. Open the [latest release](https://github.com/setdef/PokaYokeMutation/releases/latest), and download the file for yours:

| Your computer | The end of the file's name |
| - | - |
| Mac with Apple silicon | `arm64-darwin.gem` |
| Linux on x86_64 | `x86_64-linux.gem` |
| Linux on ARM64 | `aarch64-linux.gem` |
| Windows on x64 | `x64-mingw-ucrt.gem` |
| Windows on ARM64 | `aarch64-mingw-ucrt.gem` |

Install the file, then ask `pym` for its version. This is the command for a Mac with Apple silicon; put the path of the file you downloaded in place of the one shown:

```sh
gem install --local --no-document ~/Downloads/pym-0.2.8-arm64-darwin.gem
pym --version
```

`pym` prints the version it installed, such as:

```text
0.2.8
```

If `gem install` or `pym --version` prints an error instead, [How to install Poka-Yoke Mutation](../how-to/install-pym.md) has the steps for each system, and [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md) lists what `pym` runs on.

## Write the configuration file

`pym` needs to know which test runner runs your poka-yokes. `pym init` asks, and writes the answers to a configuration file. Run it, and press Enter at each question to take the answer in brackets:

```sh
pym init
```

```text
Test runner (minitest or rspec) [minitest]:
Reporters, separated by commas (clear-text, progress, json, html, dashboard) [clear-text,progress,html]:
Wrote .config/pym/config.kdl, with the test runner "minitest" and the reporters "clear-text", "progress", and "html". Every other option has its default, and pym verify reads the file.
```

`pym` suggested `minitest` because the shop keeps its poka-yokes in a `test/` folder. Open `.config/pym/config.kdl`. It holds the two answers, one option to a line:

```kdl
test-runner minitest
reporters clear-text progress html
```

[`test-runner`](../reference/pym-config-kdl.md#test-runner) holds the test runner that runs your poka-yokes, and [`reporters`](../reference/pym-config-kdl.md#reporters) holds the names of the logs that `pym` writes.

## Verify the poka-yokes

Now we start a [verification](../reference/glossary.md#verification). `pym` makes [red rabbits](../reference/glossary.md#red-rabbit), each one your code with one known defect, runs each through your poka-yokes, and reports the ones they miss:

```sh
pym verify
```

The output is long, and reading it is the skill this tutorial is about, so it's normal if it takes a while to make sense of. We go through it one part at a time.

First comes the [green rabbit test](../reference/glossary.md#green-rabbit-test): `pym` runs your unchanged code through your poka-yokes once, before any red rabbit, and every poka-yoke has to pass. Your times will differ from these:

```text
In the green rabbit test, 3 poka-yokes accepted your unchanged code in 0 seconds: 1 ms inside the poka-yokes and 0 ms outside them, which pym adds to each red rabbit's time limit.
```

While `pym` runs the red rabbits through your poka-yokes, it shows a line in your terminal that counts the red rabbits run through your poka-yokes so far, and how many were falsely accepted. `pym` redraws the line in place until the verification ends.

Then `pym` prints its log. It starts with your poka-yokes, and how many red rabbits each one [rejected](../reference/glossary.md#rejected), by failing with that red rabbit in your code:

```text
All poka-yokes/invoice_test.rb
  ✓ test_no_discount_below_the_threshold (rejected 14)
  ✓ test_subtotal_adds_each_price_times_its_quantity (rejected 1)
  ✓ test_ten_percent_off_from_the_threshold (rejected 7)
```

Next come the red rabbits that the poka-yokes missed. Find the one marked `[FalselyAccepted]`:

```text
[FalselyAccepted] EqualityOperator
lib/invoice.rb:31:6
-       (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
+       (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
Controls:
    test_no_discount_below_the_threshold
    test_ten_percent_off_from_the_threshold
```

This red rabbit is your code with `>=` changed to `>`, at line 31 of `lib/invoice.rb`. That's a defect that a person or an agent could leave by mistake, and with it, an invoice of exactly $100 comes to $100 instead of $90. The `Controls:` line lists the red rabbit's [controls](../reference/glossary.md#controls), the two poka-yokes that run that line. Both ran with the red rabbit in your code, and neither failed, so the red rabbit was [falsely accepted](../reference/glossary.md#falselyaccepted).

The other five red rabbits are marked `[NoControls]`. All five change line 41, in `overdue?`. Here is the first:

```text
[NoControls] BlockStatement
lib/invoice.rb:41:5
-       today > @due_on
+       nil
```

No poka-yoke calls `overdue?`, so none ran the code these red rabbits change, and each has [no controls](../reference/glossary.md#nocontrols). `pym` can't run a red rabbit through a poka-yoke that doesn't exist.

Both kinds are [misses](../reference/glossary.md#miss). The log ends with a table of the counts, and the [miss rate](../reference/glossary.md#miss-rate):

```text
All files   | 21.43 |       4.35 |         22 |         0 |                  1 |             5 |              0 |              0 |
```

```text
Miss rate 21.43%, in the yellow zone.
```

Of the 28 red rabbits, your poka-yokes rejected 22 and missed 6, which makes a miss rate of 21.43%. Lower is better. `pym` shows the miss rate in a [zone](../reference/glossary.md#zone): with the defaults, a miss rate over 20% is in the yellow zone, and one over 40% is in the red zone. You change those limits with [`zone.yellow`](../reference/pym-config-kdl.md#zoneyellow) and [`zone.red`](../reference/pym-config-kdl.md#zonered).

## Find the red rabbit in the HTML log

`pym` also wrote the log as a web page. Open `reports/mutation/mutation.html` in your browser, and select `invoice.rb`. The page shows each red rabbit at its place in the code. Find the mark on line 31 and select it: the page shows the same change, `>` in place of `>=`.

The HTML log shows each status by its name in the log's schema, so the red rabbit falsely accepted shows as `Survived` there. [Reporters and their logs](../reference/reporters-and-logs.md) describes each log.

## Strengthen a poka-yoke

Each miss calls for a [countermeasure](../reference/glossary.md#countermeasure). For the red rabbit falsely accepted, a poka-yoke already runs the line, so we strengthen one: we make it check the case it lets through.

Before you change anything, predict: what total should an invoice with one item at exactly $100 have, and what does the red rabbit's code give instead?

The discount starts at $100, so the total should be $90. With `>` in place of `>=`, the discount starts only over $100, and the total stays $100. Add that case to `test_ten_percent_off_from_the_threshold`, in `test/invoice_test.rb`. The line marked `+` is the one to add:

```diff
--- test/invoice_test.rb
+++ test/invoice_test.rb
   def test_ten_percent_off_from_the_threshold
     assert_equal(180_00, total_of(200_00))
+    assert_equal(90_00, total_of(100_00))
   end
```

Verify again:

```sh
pym verify
```

The strengthened poka-yoke rejected one more red rabbit than before, and the log has no `[FalselyAccepted]` entry:

```text
  ✓ test_ten_percent_off_from_the_threshold (rejected 8)
```

```text
Miss rate 17.86%, in the green zone.
```

The miss rate is in the green zone, and the five red rabbits that change `overdue?` are left, still with no controls. A miss rate in the green zone doesn't mean that every miss has its answer, so we answer those five too.

## Implement a poka-yoke

No poka-yoke runs `overdue?`, so strengthening one won't help. The countermeasure is to implement a poka-yoke that calls it. An invoice due on March 31 isn't overdue on March 31, and it is overdue on April 1. Add a poka-yoke that checks both days, after `test_ten_percent_off_from_the_threshold`:

```diff
--- test/invoice_test.rb
+++ test/invoice_test.rb
     assert_equal(90_00, total_of(100_00))
   end
+
+  # An invoice is overdue from the day after its due day, and not on it.
+  def test_overdue_only_after_the_due_day
+    invoice = Invoice.new(due_on: Date.new(2026, 3, 31))
+
+    refute(invoice.overdue?(Date.new(2026, 3, 31)))
+    assert(invoice.overdue?(Date.new(2026, 4, 1)))
+  end
```

Verify again:

```sh
pym verify
```

The poka-yoke you added rejected all five red rabbits that change `overdue?`, so your poka-yokes rejected every red rabbit:

```text
  ✓ test_overdue_only_after_the_due_day (rejected 5)
```

```text
Miss rate 0.00%, in the green zone.
```

## Pull the andon cord

A zone only shows where the miss rate stands. To have `pym` signal a miss rate that's too high, set [`andon`](../reference/pym-config-kdl.md#andon): when the miss rate is over that value, `pym` pulls the [andon](../reference/glossary.md#andon) cord, by exiting with status 1, so that a CI build can fail. Your team chooses the value; [About the zones and the andon cord](../explanation/zones-and-the-andon-cord.md) discusses how. Here we set it to 0, so that `pym` pulls the cord for any miss. Add the line to `.config/pym/config.kdl`:

```diff
--- .config/pym/config.kdl
+++ .config/pym/config.kdl
 reporters clear-text progress html
+andon 0
```

To see the cord pulled, let a miss back in: remove the line you added to `test_ten_percent_off_from_the_threshold`.

```diff
--- test/invoice_test.rb
+++ test/invoice_test.rb
     assert_equal(180_00, total_of(200_00))
-    assert_equal(90_00, total_of(100_00))
   end
```

Verify again:

```sh
pym verify
```

The red rabbit at line 31 is falsely accepted again, and `pym` pulls the cord:

```text
Andon cord pulled: the miss rate, 3.57%, is over 0% (andon).
```

Check the status that `pym` exited with (in PowerShell, `echo $LASTEXITCODE`):

```sh
echo $?
```

```text
1
```

Put the line back in `test_ten_percent_off_from_the_threshold`, and verify once more:

```diff
--- test/invoice_test.rb
+++ test/invoice_test.rb
     assert_equal(180_00, total_of(200_00))
+    assert_equal(90_00, total_of(100_00))
   end
```

```sh
pym verify
```

```text
Miss rate 0.00%, in the green zone.
```

```sh
echo $?
```

```text
0
```

With no miss, `pym` exits with status 0.

You can now verify a project's poka-yokes with `pym`, read its log, and answer a miss by strengthening a poka-yoke or implementing one. Next, [Answer every kind of miss](answer-every-kind-of-miss.md) takes you through the other answers a miss can call for.
