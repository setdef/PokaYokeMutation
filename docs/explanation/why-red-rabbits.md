# About verifying poka-yokes with red rabbits

![Pym, the red rabbit, stands on a stool and swaps one gear of a clockwork for a glowing red one with tweezers, beside a twin clockwork left as it was.](../images/swapped-gear.webp)

When your automated tests pass, you know that your code gives the results they check for, on the inputs they try. You don't yet know whether they would fail if the code were wrong. **Poka-Yoke Mutation** answers that second question: `pym` puts one known defect at a time into your code, and for each one, finds out whether one of your automated tests fails. Here is why that is worth doing for tests that already pass, and why the miss rate that `pym` reports shows more than code coverage can.

If you know mutation testing, this is the same method, written in the words of Lean manufacturing. [About Poka-Yoke Mutation's use of the Ubiquitous Language of Lean](lean-words.md) says why, and [Poka-Yoke Mutation for those coming from Stryker Mutator](../reference/coming-from-stryker-mutator.md) pairs each term with its counterpart.

## Poka-yokes, and the chain from an error to a failure

In a factory, a [poka-yoke](../reference/glossary.md#poka-yoke) is a device that prevents a worker's mistake, or detects it right after it happens: a fixture that only accepts a part the right way round, or a sensor that checks every part for a clip before it moves on. Your automated tests are your poka-yokes. Each is a check that should reject code with a defect in it, before that code reaches the people who use it.

Three words name the links of the chain that a poka-yoke guards:

- An [error](../reference/glossary.md#error) is what a person or an agent does by mistake, such as typing `>` instead of `>=`.
- A [defect](../reference/glossary.md#defect) is what the error leaves in the code: the `>` itself, which is incorrect whether or not anything has gone wrong yet.
- A [failure](../reference/glossary.md#failure) is the event when the code with the defect runs on an input where it goes wrong, such as the shop charging full price for an invoice that should have had a discount.

Your poka-yokes stand between the defect and the failure. A poka-yoke [detects](../reference/glossary.md#detected) a defect by failing while the defect is in your code, so that you hear about it from your poka-yokes and not from a customer.

## Why a poka-yoke that passes still needs verifying

A poka-yoke that passes on correct code has shown only half of its job. It accepts what it should accept. Running it on correct code can't show whether it rejects what it should, because correct code has nothing in it to reject.

EASE gives the example of a plant that fitted a proximity sensor to check every part for a metal clip, checked that it worked on its first day, and later found that a foil wrapper stuffed into the sensor's fixture made the machine pass every part ([EASE](https://www.ease.io/blog/poka-yoke-verification/)). Good parts kept passing, as they should, so the day's work looked normal while the machine let every bad part through. Art of Lean's advice is to check a device by making, on purpose, the error it is meant to catch ([Art of Lean](https://artoflean.com/reference/poka-yoke/)). The part made for that check is a red rabbit: a part with a known defect, run through the machine to see whether the machine rejects it. Checking a factory's poka-yokes this way, at a set time such as the start of each shift, is [error-proofing verification](../reference/glossary.md#error-proofing-verification).

Your poka-yokes can fail at their job in the same quiet way. An assertion is written against the wrong value, a poka-yoke sets up a case and checks nothing about it, or a branch that no poka-yoke reaches stays in after a refactoring. Your poka-yokes pass in each case. `pym` checks them the way a worker checks the sensor with a red rabbit. It simulates errors: for each error it can simulate at a place in your code, it makes a [red rabbit](../reference/glossary.md#red-rabbit), which is your code with the one defect that error leaves, and runs it through your poka-yokes. If one of them fails, it has [rejected](../reference/glossary.md#rejected) the red rabbit. If all of them pass, they have [falsely accepted](../reference/glossary.md#falselyaccepted) it, and you have found a defect your poka-yokes would let through.

The factory's check has a second half, which `pym` keeps too. A known-good part, a green rabbit, should pass, because a device that rejects good parts gives a [false alarm](../reference/glossary.md#false-alarm), and its rejections of bad parts mean nothing. So `pym` first runs your unchanged code through your poka-yokes, in the [green rabbit test](../reference/glossary.md#green-rabbit-test). [About the steps of a verification](inside-a-verification.md) explains why it does that first, and what else it learns from it.

## Defects that poka-yokes which pass can let through

The examples in this section use Acme's shop, a Ruby library whose `lib/invoice.rb` defines `Invoice`. An invoice gets a 10% discount once its subtotal reaches 100, and it is overdue when it is unpaid after its due date:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
require "date"

class Invoice
  DISCOUNT_THRESHOLD = 100
  DISCOUNT = 0.1
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT)

  # An invoice for line_items, each a hash with a :price and a :quantity,
  # due on the Date due_on.
  def initialize(line_items, due_on:, paid: false)
    @line_items = line_items
    @due_on = due_on
    @paid = paid
  end

  # The sum of each line item's price times its quantity.
  def subtotal
    @line_items.sum { |item| item[:price] * item[:quantity] }
  end

  # 10% of the subtotal once the subtotal reaches 100, and 0 below it.
  def discount
    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT : 0
  end

  # The subtotal less the discount.
  def total
    subtotal - discount
  end

  # Whether the invoice is unpaid on the Date today, after its due date.
  def overdue?(today)
    !@paid && today > @due_on
  end
end
```
<!-- SPDX-SnippetEnd -->

Its poka-yokes are three Minitest tests in `test/invoice_test.rb`, and all three pass:

- `test_subtotal` checks that three items at 20 make a subtotal of 60.
- `test_no_discount_below_threshold` checks that an invoice of one item at 50 has a total of 50.
- `test_discount_above_threshold` checks that an invoice of one item at 150 has a total of 135.

Among the red rabbits `pym` makes from `lib/invoice.rb`, three show the kinds of defect that poka-yokes like these let through. Each block shows one line of `Invoice` as a change, the way `pym`'s log shows a red rabbit: the line starting with `-` is your code, and the line starting with `+` is the red rabbit's. The `+` line is a defect made on purpose, to run through the poka-yokes, and not code to copy.

### A boundary that no poka-yoke checks

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```diff
-    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT : 0
+    (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT : 0
```
<!-- SPDX-SnippetEnd -->

Two poka-yokes run this line, with subtotals of 50 and 150. At both subtotals, `>` gives the same result as `>=`, so both poka-yokes pass, and they falsely accept the red rabbit. With that defect in the code, an invoice of exactly 100 is charged the full 100. The red rabbit that changes `>=` to `<` fares differently: with that defect in the code, the totals at 50 and at 150 are both wrong, so those two poka-yokes reject it. Your poka-yokes check which side of the threshold an invoice is on, but not where the threshold is.

### A value that poka-yokes run but never check

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```diff
-  def initialize(line_items, due_on:, paid: false)
+  def initialize(line_items, due_on:, paid: true)
```
<!-- SPDX-SnippetEnd -->

Every poka-yoke makes an invoice, so every poka-yoke runs this line, and none of them checks whether the invoice is paid. All three pass, and they falsely accept the red rabbit. With that defect in the code, every new invoice counts as paid.

### Code that no poka-yoke runs

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```diff
-    !@paid && today > @due_on
+    !@paid || today > @due_on
```
<!-- SPDX-SnippetEnd -->

No poka-yoke calls `overdue?`, so no poka-yoke can reject any red rabbit made from it. Such a red rabbit has [no controls](../reference/glossary.md#nocontrols): its [controls](../reference/glossary.md#controls) would be the poka-yokes that run the code it changes, and there are none. With that defect in the code, an invoice paid long ago counts as overdue once its due date has passed.

Each of these is a [miss](../reference/glossary.md#miss): a red rabbit falsely accepted, or one with no controls. Each simulated error changes one [language construct](../reference/glossary.md#language-construct), such as a comparison or a `true` or `false`, and [Language constructs](../reference/language-constructs.md) lists every one and the changes `pym` makes in it.

## What the miss rate counts, and what code coverage can't show

A code coverage tool records which lines of your code ran while your automated tests ran. In Acme's shop it would show the body of `overdue?` as never run, and every other line of `Invoice` as run. From that report you would see that no poka-yoke could detect a defect in `overdue?`. You wouldn't see the other two: the threshold's line and the `paid: false` line both ran under the poka-yokes, and the poka-yokes let a defect in either one through. A line that ran is a line that a poka-yoke could have checked, not one that it did check.

The [miss rate](../reference/glossary.md#miss-rate) counts both kinds of miss. Of the red rabbits that your poka-yokes could have missed, it is the share they did miss, as a percentage: the red rabbits falsely accepted and the red rabbits with no controls, over those two together with the red rabbits detected. Lower is better. Code coverage shows where your poka-yokes can't detect anything; the miss rate also shows how much of what they run they would let through. [Statuses, counts, and miss rates](../reference/statuses-counts-and-miss-rates.md) has the rule for each status and the arithmetic.

### Why the miss rate counts red rabbits with no controls

`pym` can't run a red rabbit through a poka-yoke that doesn't exist, so a red rabbit with no controls never meets a poka-yoke at all. It still counts as a miss, for two reasons.

The first is what happens to the defect. A defect in code that no poka-yoke runs reaches the people who use your software as surely as one that your poka-yokes run and falsely accept. From their side, the two misses look the same.

The second is what a rate that left them out would reward. Suppose you delete a poka-yoke, and every red rabbit it rejects, another poka-yoke rejects too. The red rabbits that it alone controlled were all falsely accepted, and now they have no controls. Counted only over the red rabbits with controls, the rate falls, though your poka-yokes now check less. Counted the way the miss rate counts, the rate stays where it was, because each of those red rabbits moved from one kind of miss to the other. A measure that improves when you remove checks would mislead whoever reads it.

The rate over controlled red rabbits answers a narrower question, though: how well do the poka-yokes that run your code check it? `pym` shows it beside the miss rate, as the [miss rate based on controlled red rabbits](../reference/glossary.md#miss-rate-based-on-controlled-red-rabbits). Where the two are far apart, most of your misses are code that no poka-yoke runs. `pym` shows both in [zones](../reference/glossary.md#zone), and pulls the [andon](../reference/glossary.md#andon) cord over the miss rate alone; [About the zones and the andon cord](zones-and-the-andon-cord.md) explains how a team chooses where those limits go.

## A countermeasure for each miss

A miss is a defect your poka-yokes would let through, so each one calls for a [countermeasure](../reference/glossary.md#countermeasure): something you change so that the next red rabbit like it is rejected, or can't be made at all. In Acme's shop:

- For the threshold, strengthen a poka-yoke that runs the line: add an assertion for a subtotal of exactly 100. With the red rabbit that changes `>=` to `>` in the code, the total at 100 is then 100, not 90, and that poka-yoke rejects the red rabbit.
- For `overdue?`, implement a poka-yoke that calls it, with a paid invoice and an unpaid one, before and after the due date. If nothing in the shop calls `overdue?`, remove it instead: code that nobody runs can't fail anyone, and its red rabbits go with it.
- For `paid: false`, the poka-yoke for `overdue?` is enough, as long as one of its invoices leaves out `paid`: such an invoice is overdue after its due date only if a new invoice starts unpaid. If you removed `overdue?`, nothing reads `paid` any more, and it can go too.

The question each answer starts from is the same: what would a poka-yoke have to check to reject this red rabbit, and should it? Sometimes the answer is that no poka-yoke should, and you accept the red rabbit with a [deviation permit](../reference/glossary.md#deviation-permit). [About deviation permits](when-to-permit.md) explains when that is the right answer, and [How to choose a countermeasure for a miss](../how-to/answer-a-miss.md) has the steps for reading a miss and choosing among the countermeasures.
