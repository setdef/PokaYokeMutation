# How to choose a countermeasure for a miss

![Pym, the red rabbit, crouches on a stone pedestal and points between two unrolled scrolls, one marked with a red X and the other with a shield, with a balance standing between them.](../images/two-scrolls.webp)

This guide starts from one [miss](../reference/glossary.md#miss) in the clear-text log of a [verification](../reference/glossary.md#verification): a [red rabbit](../reference/glossary.md#red-rabbit) listed as `[FalselyAccepted]` or `[NoControls]`. It ends with a [countermeasure](../reference/glossary.md#countermeasure): the code removed, a [poka-yoke](../reference/glossary.md#poka-yoke) implemented, or a poka-yoke strengthened. The examples use Acme's shop, whose `Invoice` class is in `lib/invoice.rb` and whose Minitest poka-yokes are in `test/invoice_test.rb`.

## Choose by what you find

| When | Countermeasure |
| - | - |
| Nothing in your project needs the code in the entry | Remove the code |
| The entry is `[NoControls]` | Implement a poka-yoke that runs the line and checks its result |
| The entry is `[FalselyAccepted]`, with `Controls:` | Strengthen a poka-yoke, so that it fails with the changed line |
| The entry is `[FalselyAccepted]`, with `Ran this red rabbit through every poka-yoke.` | Implement or strengthen a poka-yoke that checks the value the line sets when its file loads |

Check the first row before the others: a countermeasure for code that nothing needs is wasted work.

If your team accepts the red rabbit's defect instead, with a reason it can state, that is a [deviation permit](../reference/glossary.md#deviation-permit), not a countermeasure: [How to grant a deviation permit for red rabbits](grant-a-permit.md) has the steps, and [About deviation permits](../explanation/when-to-permit.md) discusses when one is right.

## Read the entry

`pym verify` lists each miss after the tree of poka-yokes. This entry comes from a verification of Acme's shop:

```text
[FalselyAccepted] EqualityOperator
lib/invoice.rb:19:5
-       subtotal >= DISCOUNT_THRESHOLD ? subtotal * DISCOUNT_RATE : 0
+       subtotal > DISCOUNT_THRESHOLD ? subtotal * DISCOUNT_RATE : 0
Controls:
    test_discount_above_threshold
    test_no_discount_below_threshold
```

- The first line has the red rabbit's status and its [language construct](../reference/glossary.md#language-construct).
- The second line has the file, the line, and the column where `pym` simulated the error.
- The `-` line is your code, and the `+` line is the same code with the red rabbit's defect.
- `Controls:` lists the red rabbit's [controls](../reference/glossary.md#controls): the poka-yokes that ran that code in the [green rabbit test](../reference/glossary.md#green-rabbit-test). `pym` ran the red rabbit through each of them, and none failed. The list has three at most, then a line such as `and 1 more poka-yoke`.

An entry with `[NoControls]` has the first four parts and no `Controls:` list. The HTML log, `reports/mutation/mutation.html`, shows the same red rabbits beside your code. [Reporters and their logs](../reference/reporters-and-logs.md) describes each log, and [Statuses, counts, and miss rates](../reference/statuses-counts-and-miss-rates.md) has the rule behind each status.

Several entries at one place usually call for one countermeasure: in Acme's shop, five red rabbits with no controls are at `lib/invoice.rb:27:5`, and one new poka-yoke rejects all five.

## When nothing needs the code, remove it

Search your project for what calls or reads the code in the entry. When nothing does, delete the code, and `pym` stops making red rabbits from it.

This entry comes from a later verification, after Acme's shop added a constant that `Invoice` sets when `lib/invoice.rb` loads:

```text
[FalselyAccepted] StringLiteral
lib/invoice.rb:4:14
-     CURRENCY = "USD"
+     CURRENCY = ""
Ran this red rabbit through every poka-yoke.
```

Nothing in Acme's shop reads `CURRENCY`, so the countermeasure is to delete the line. Keep the code when a caller outside the project needs it, such as a method of a gem that other projects call, and choose one of the countermeasures that follow.

## When the red rabbit has no controls, implement a poka-yoke

`[NoControls]` means that no poka-yoke ran the line, so none could reject a red rabbit there. Implement a poka-yoke that runs the line and checks its result. This is one of the five entries at line 27, where `Invoice#overdue?` compares a day with the invoice's due date:

```text
[NoControls] EqualityOperator
lib/invoice.rb:27:5
-       today > @due_on
+       today >= @due_on
```

Each poka-yoke of Acme's shop starts from an invoice that `setup` makes, due on 31 December 2026. A poka-yoke for `overdue?` checks the day after that date and the date itself:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
class InvoiceTest < Minitest::Test
  # Each poka-yoke starts from an invoice due on 31 December 2026.
  def setup
    @invoice = Invoice.new(Date.new(2026, 12, 31))
  end

  # The other poka-yokes in test/invoice_test.rb stay as they are.

  # An invoice is overdue the day after its due date, and not on the date itself.
  def test_overdue_after_due_date
    assert(@invoice.overdue?(Date.new(2027, 1, 1)))
    refute(@invoice.overdue?(Date.new(2026, 12, 31)))
  end
end
```
<!-- SPDX-SnippetEnd -->

A poka-yoke that calls `overdue?` and ignores the result becomes a control of the line, and then falsely accepts each of these red rabbits: the misses stay misses, as `[FalselyAccepted]`. Check the result, and check it on the due date itself, where `>` and `>=` give different answers.

## When the red rabbit has controls, strengthen a poka-yoke

`[FalselyAccepted]` with `Controls:` means that poka-yokes ran the line and falsely accepted the red rabbit. Compare the `-` and `+` lines, and find an input on which they give different results. For `>=` and `>` at `DISCOUNT_THRESHOLD`, that input is a subtotal of exactly 100: your code gives a discount, and the code with the red rabbit's defect doesn't.

Write a check of that input:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
@invoice.add(100)
assert_equal(90, @invoice.total)
```
<!-- SPDX-SnippetEnd -->

Add the check to the control whose job covers that input. Or, to give the case a name of its own, implement a poka-yoke for it beside the controls: Acme's shop puts these lines in a poka-yoke named `test_discount_at_threshold`.

## When `pym` ran the red rabbit through every poka-yoke

`Ran this red rabbit through every poka-yoke.` takes the place of `Controls:` for a [static red rabbit](../reference/glossary.md#static-red-rabbit): its line runs once, when its file loads, so `pym` ran it through every poka-yoke, and none failed. No poka-yoke checks the value that the line sets. Implement a poka-yoke that checks what depends on that value, or strengthen one that already uses it. When nothing depends on it, as with `CURRENCY` in Acme's shop, remove the line.

## Check the countermeasure

Run `pym verify` again. To verify only the file you changed, give it with `-s`:

```sh
pym verify -s lib/invoice.rb
```

After a removal or a new or stronger poka-yoke, the entry is gone from the clear-text log. When a new poka-yoke rejects the red rabbit, `pym` counts it in the tree of poka-yokes, under that poka-yoke's name, such as `test_discount_at_threshold (rejected 1)`. When the entry is still there, compare its `-` and `+` lines again with what your poka-yoke checks.
