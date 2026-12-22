# How to grant a deviation permit for red rabbits

![Pym, the red rabbit, presses a stamp into green wax on a scroll, leaving a seal that reads PERMIT, beside a stack of tied scrolls and books with check-marked tags.](../images/permit-seal.webp)

This guide shows how to accept a [red rabbit](../reference/glossary.md#red-rabbit) that your [poka-yokes](../reference/glossary.md#poka-yoke) miss, with a [deviation permit](../reference/glossary.md#deviation-permit): a `# pym permit` comment with your reason, or the `permit` option for a [language construct](../reference/glossary.md#language-construct) in every file. Either way, `pym` still makes the red rabbit, gives it the status [`Ignored`](../reference/glossary.md#ignored), and doesn't run it through your poka-yokes, and the [miss rate](../reference/glossary.md#miss-rate) doesn't count it.

A permit isn't a [countermeasure](../reference/glossary.md#countermeasure): it accepts the miss instead of answering it. Grant one only once you've decided that no poka-yoke should reject the red rabbit. To weigh the countermeasures first, read [How to choose a countermeasure for a miss](answer-a-miss.md), and for when a permit is the right answer, [About deviation permits](../explanation/when-to-permit.md).

The examples start from Acme's shop with coupons, the folder [`docs/examples/shop/coupons/`](../examples/shop/coupons/README.md). There, `pym verify` prints this red rabbit, [falsely accepted](../reference/glossary.md#falselyaccepted), in its [clear-text log](../reference/reporters-and-logs.md#clear-text):

```text
[FalselyAccepted] StringLiteral
lib/coupon.rb:22:26
-       raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)
+       raise(ArgumentError, "") unless percent.between?(1, 100)
Controls:
    test_refuses_0_percent
    test_refuses_more_than_100_percent
```

Its [controls](../reference/glossary.md#controls) check that `Coupon.new` raises an `ArgumentError`, and none checks the message. Acme's team decides that the message is for people, and that no poka-yoke should check its wording.

## Choose a comment or the option

| Permit | The red rabbits it covers | The reason in the log |
| - | - | - |
| `# pym permit next-line` | Those whose language construct it lists, on the next line that holds code | Yours |
| `# pym permit`, then `# pym end permit` | Those whose language construct it lists, on every line from the first comment to the second | Yours |
| The `permit` option | Those whose language construct it lists, in every file in [scope](../reference/glossary.md#scope) | `Ignored under a deviation permit: the permit option lists "StringLiteral".`, for `StringLiteral` |

Start with a `next-line` comment. It covers only the red rabbits you looked at, and your reason stays next to the code, where whoever changes the line reads it.

A wider permit covers red rabbits that you haven't looked at. In the coupons, a `# pym permit StringLiteral` comment before `Coupon.parse`, ended after `initialize`, covers three red rabbits, and the `permit` option covers four. Among them is the `":"` that `parse` splits a coupon's text on, which isn't a message at all. Use a range or the option only when your team accepts every red rabbit of that construct on those lines, or in every file in scope.

## Grant a permit for the next line

1. On a line by itself, right before the line of code, write `# pym permit next-line`, the name of the language construct as it is spelled on [Language constructs](../reference/language-constructs.md), a colon, and your reason:

   <!-- SPDX-SnippetBegin -->
   <!-- SPDX-License-Identifier: MIT-0 -->
   <!-- SPDX-SnippetCopyrightText: 2026 setdef -->
   ```ruby
   # lib/coupon.rb
   # A coupon that takes a percentage off an invoice.
   class Coupon
     # Coupon.parse and the attributes, as they were.

     # A coupon named +code+ that takes +percent+ percent off, from 1 to 100.
     def initialize(code, percent)
       # pym permit next-line StringLiteral: the poka-yokes check the class of the error, and its message is for people
       raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)

       @code = code
       @percent = percent
     end

     # The other methods, as they were.
   end
   ```
   <!-- SPDX-SnippetEnd -->

   Write a reason that whoever reads the line can check. To cover more than one language construct, separate their names with commas, or write `all`. [Deviation permit comments](../reference/deviation-permit-comments.md) has the whole grammar, with the spacing that `pym` requires.

2. Run a [verification](../reference/glossary.md#verification):

   ```sh
   pym verify
   ```

   `pym` no longer lists the red rabbit in the clear-text log, and counts 1 red rabbit falsely accepted, where it counted 2 before:

   ```text
   ------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
               |        % Miss rate |            |           |                    |               |                |                |
   File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
   ------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
   All files   | 17.19 |       1.85 |         53 |         0 |                  1 |            10 |              0 |              0 |
    coupon.rb  | 42.31 |       6.25 |         15 |         0 |                  1 |            10 |              0 |              0 |
    invoice.rb |  0.00 |       0.00 |         38 |         0 |                  0 |             0 |              0 |              0 |
   ------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
   Miss rate 17.19%, in the green zone.
   ```

3. Open `reports/mutation/mutation.html`. The clear-text log doesn't list red rabbits with the status `Ignored`, and the [HTML log](../reference/reporters-and-logs.md#html) does: it lists this one, on line 23 now that the comment is on line 22, with your reason in its details.

If `pym` prints a warning for the comment, the comment has a name that isn't a language construct's, and `pym` leaves that name out of the permit. With `StringLitteral` for `StringLiteral`, the red rabbit stays falsely accepted, and `pym` prints:

```text
lib/coupon.rb:22: warning: "StringLitteral" isn't the name of a language construct, so pym leaves it out of this comment. The valid names are ArithmeticOperator, ArrayDeclaration, AssignmentOperator, BlockStatement, BooleanLiteral, CallExpression, ConditionalExpression, EqualityOperator, LogicalOperator, MethodExpression, NullLiteral, NumberLiteral, ObjectLiteral, OptionalChaining, RangeOperator, Regex, StringLiteral, SymbolLiteral, UnaryOperator.
```

Correct the name, and run a verification again.

## Grant a permit for a language construct everywhere

1. In `.config/pym/config.kdl`, add the [`permit`](../reference/pym-config-kdl.md#permit) option with the construct's name. `pym` gives each red rabbit that the option covers the same reason, which doesn't say why, so write your team's reason in a comment above it:

   <!-- SPDX-SnippetBegin -->
   <!-- SPDX-License-Identifier: MIT-0 -->
   <!-- SPDX-SnippetCopyrightText: 2026 setdef -->
   ```kdl
   // Every string in lib/ is a message for people, and no poka-yoke checks its words.
   permit StringLiteral
   ```
   <!-- SPDX-SnippetEnd -->

   To permit a construct for one verification alone, give the flag instead: `pym verify --permit StringLiteral`.

2. Run a verification. In the coupons, `pym` counts 0 red rabbits falsely accepted, and 2 fewer with [no controls](../reference/glossary.md#nocontrols):

   ```text
   ------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
               |        % Miss rate |            |           |                    |               |                |                |
   File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
   ------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
   All files   | 13.11 |       0.00 |         53 |         0 |                  0 |             8 |              0 |              0 |
    coupon.rb  | 34.78 |       0.00 |         15 |         0 |                  0 |             8 |              0 |              0 |
    invoice.rb |  0.00 |       0.00 |         38 |         0 |                  0 |             0 |              0 |              0 |
   ------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
   Miss rate 13.11%, in the green zone.
   ```

3. In `reports/mutation/mutation.html`, check each red rabbit with the status `Ignored` against your reason. Each has the reason `Ignored under a deviation permit: the permit option lists "StringLiteral".` In the coupons, the HTML log lists four: the two messages, the coupon's line on the invoice, and the `":"` in `Coupon.parse`. That `":"` isn't a message, so the team's reason doesn't hold for it, and the two red rabbits in `Coupon.parse` had no controls: they were [misses](../reference/glossary.md#miss) that call for a poka-yoke. Here the option covers more than the team accepts, so remove it, and grant a permit for the next line instead.

`pym` takes a name in the option only in the case of letters on [Language constructs](../reference/language-constructs.md), and a name in a comment in any case. For a name in the option that it doesn't take, `pym` stops with [exit status 2](../reference/pym-command.md#exit-statuses-of-pym-verify) before it makes any red rabbit:

```sh
# Wrong: in the option, pym takes StringLiteral, not stringliteral
pym verify --permit stringliteral
```

```text
"--permit" on the command line has an unknown language construct name: stringliteral. The valid names are ArithmeticOperator, ArrayDeclaration, AssignmentOperator, BlockStatement, BooleanLiteral, CallExpression, ConditionalExpression, EqualityOperator, LogicalOperator, MethodExpression, NullLiteral, NumberLiteral, ObjectLiteral, OptionalChaining, RangeOperator, Regex, StringLiteral, SymbolLiteral, UnaryOperator.
```

## When a reason no longer holds

A permit stays until someone deletes it. When the code or the team's decision changes, delete the comment or the option's name, and run a verification: `pym` runs the red rabbit through your poka-yokes again, and the log shows whether they reject it. [`Ignored`](../reference/statuses-counts-and-miss-rates.md#ignored) in the statuses reference has how such red rabbits count.
