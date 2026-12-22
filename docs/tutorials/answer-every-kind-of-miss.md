# Answer every kind of miss

![Pym, the red rabbit, hammers a steel plate onto a shield at a workbench, beside a basket with a discarded gear in it and a scroll closed with a green seal.](../images/three-answers.webp)

In this tutorial, we verify the poka-yokes of the coupons that a teammate added to Acme's shop, and answer each [miss](../reference/glossary.md#miss) they leave. Two misses call for a [countermeasure](../reference/glossary.md#countermeasure): we strengthen a [poka-yoke](../reference/glossary.md#poka-yoke) for a line that a customer reads, and remove code that nothing calls. One miss the team accepts, so we grant a [deviation permit](../reference/glossary.md#deviation-permit) for its [red rabbit](../reference/glossary.md#red-rabbit). Each answer is a judgment, and each step says what the judgment rests on.

The tutorial builds on [Find the defects your poka-yokes miss](find-what-your-poka-yokes-miss.md), where we installed `pym` and read its logs. With `pym` installed, you can start here, from this tutorial's folder. If you get stuck, ask on the forum, at <https://forum.setdef.com/c/pym/16>.

## Start from the coupons

Open a terminal in the folder where you cloned **Poka-Yoke Mutation**'s repository for the first tutorial. If you don't have a clone, make one:

```sh
git clone https://github.com/setdef/PokaYokeMutation.git
```

Copy the shop as this tutorial starts it, from `docs/examples/shop/coupons/` in the clone, and install its gems:

```sh
cp -R PokaYokeMutation/docs/examples/shop/coupons shop-coupons
cd shop-coupons
bundle install
```

The shop has Acme's `Invoice` in `lib/invoice.rb`, with its poka-yokes in `test/invoice_test.rb`. A teammate added coupons, in `lib/coupon.rb`. This page leaves out the file's first eight lines, a magic comment and the license, which `pym` counts in the line numbers it prints:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```ruby
# lib/coupon.rb
# A coupon that takes a percentage off an invoice.
class Coupon
  attr_reader :code, :percent

  # The coupon that +text+ writes as CODE:PERCENT, as the old shop wrote
  # coupons.
  def self.parse(text)
    code, percent = text.strip.split(":", 2)
    raise(ArgumentError, "write a coupon as CODE:PERCENT") if percent.nil? || percent.empty?

    new(code.upcase, Integer(percent))
  end

  # A coupon named +code+ that takes +percent+ percent off, from 1 to 100.
  def initialize(code, percent)
    raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)

    @code = code
    @percent = percent
  end

  # What the coupon takes off +amount+, in cents.
  def amount_off(amount)
    amount * percent / 100
  end

  # The coupon's line on the invoice.
  def line
    "Coupon #{code}: #{percent}% off"
  end
end
```

<!-- SPDX-SnippetEnd -->

Its poka-yokes are in `test/coupon_test.rb`, and `Invoice#total` takes a coupon off what is left after the discount.

## Verify the poka-yokes of the coupons

Start a [verification](../reference/glossary.md#verification) of the shop's poka-yokes:

```sh
pym verify
```

Below its entries, the [log](../reference/glossary.md#error-proofing-verification-log) has the table of [miss rates](../reference/glossary.md#miss-rate), and the miss rate of the whole shop:

```text
------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
            |        % Miss rate |            |           |                    |               |                |                |
File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files   | 18.46 |       3.64 |         53 |         0 |                  2 |            10 |              0 |              0 |
 coupon.rb  | 44.44 |      11.76 |         15 |         0 |                  2 |            10 |              0 |              0 |
 invoice.rb |  0.00 |       0.00 |         38 |         0 |                  0 |             0 |              0 |              0 |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 18.46%, in the green zone.
```

Notice that every miss is in the row of `coupon.rb`: two red rabbits [falsely accepted](../reference/glossary.md#falselyaccepted), and ten with [no controls](../reference/glossary.md#nocontrols). Above the table, the log has an entry for each of them. The miss rate is in the green [zone](../reference/glossary.md#zone), but a miss rate in the green zone doesn't mean that every miss has its answer. We answer the misses one kind at a time.

## A line that no poka-yoke checks

Find this entry in the log:

```text
[FalselyAccepted] StringLiteral
lib/coupon.rb:37:5
-       "Coupon #{code}: #{percent}% off"
+       ""
Controls:
    test_has_a_line_for_the_invoice
```

`pym` made a red rabbit whose coupon line is empty, and ran it through `test_has_a_line_for_the_invoice`, the red rabbit's one [control](../reference/glossary.md#controls). That poka-yoke ran the line and falsely accepted the red rabbit, because it checks only that the line is a string.

Every customer with a coupon reads that line on the invoice, so a wrong line is a defect that a customer sees. The shop needs the code, and a poka-yoke runs it, so the countermeasure is to strengthen that poka-yoke until it checks the line's words. In `test/coupon_test.rb`, change the poka-yoke as this diff shows, where a line that starts with `-` goes and a line that starts with `+` takes its place:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
-  # A coupon has a line for the invoice.
+  # A coupon's line on the invoice names its code and what it takes off.
   def test_has_a_line_for_the_invoice
-    assert_kind_of(String, Coupon.new("SPRING", 25).line)
+    assert_equal("Coupon SPRING: 25% off", Coupon.new("SPRING", 25).line)
   end
```

<!-- SPDX-SnippetEnd -->

Before you verify again, predict what the log says about the red rabbit with the empty line. Then check:

```sh
pym verify
```

The entry is gone: the poka-yoke [rejected](../reference/glossary.md#rejected) the red rabbit, and the miss rate is lower:

```text
Miss rate 16.92%, in the green zone.
```

Eleven misses are left, and we answer each of them.

## Code that nothing calls

Each of the ten entries with no controls is a red rabbit whose change is in `Coupon.parse`, such as this one:

```text
[NoControls] MethodExpression
lib/coupon.rb:19:9
-       new(code.upcase, Integer(percent))
+       new(code.downcase, Integer(percent))
```

No poka-yoke ran that line in the [green rabbit test](../reference/glossary.md#green-rabbit-test), so none could reject the red rabbit. Before you implement a poka-yoke for code, ask whether anything needs the code. Search the shop for `parse`: the only match is the method itself. Its comment says that the old shop wrote coupons as text, and nothing in this shop calls it. A poka-yoke for `Coupon.parse` would check code that no order ever runs, so the countermeasure is to remove the code. In `lib/coupon.rb`, delete the method:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
   attr_reader :code, :percent

-  # The coupon that +text+ writes as CODE:PERCENT, as the old shop wrote
-  # coupons.
-  def self.parse(text)
-    code, percent = text.strip.split(":", 2)
-    raise(ArgumentError, "write a coupon as CODE:PERCENT") if percent.nil? || percent.empty?
-
-    new(code.upcase, Integer(percent))
-  end
-
   # A coupon named +code+ that takes +percent+ percent off, from 1 to 100.
```

<!-- SPDX-SnippetEnd -->

Verify again:

```sh
pym verify
```

The code is gone, and its ten misses with it:

```text
Miss rate 1.82%, in the green zone.
```

## A red rabbit that the team accepts

This is the hardest judgment of the tutorial, and it's normal to weigh it for a while. One entry is left:

```text
[FalselyAccepted] StringLiteral
lib/coupon.rb:15:26
-       raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)
+       raise(ArgumentError, "") unless percent.between?(1, 100)
Controls:
    test_refuses_0_percent
    test_refuses_more_than_100_percent
```

Both controls check that `Coupon.new` raises `ArgumentError` for a percentage outside 1 to 100, and neither checks the error's message. The message is for the developer who calls `Coupon.new` with a wrong percentage. No customer reads it, and the team decides that its words aren't a requirement of the shop. So we accept this miss: we grant a deviation permit for its red rabbit, with the team's reason. In `lib/coupon.rb`, put a permit comment on the line above the `raise`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
   def initialize(code, percent)
+    # pym permit next-line StringLiteral: the message is for developers, and its words aren't a requirement
     raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)
```

<!-- SPDX-SnippetEnd -->

With `next-line`, the permit covers only the next line, and with `StringLiteral`, only the red rabbits whose [language construct](../reference/glossary.md#language-construct) is `StringLiteral`. The text after the colon is the permit's reason.

Another team could answer the same entry with a countermeasure: strengthen `test_refuses_0_percent` to check the message too. A permit costs the team a line to keep true as the code changes, and a stronger poka-yoke costs it a check to change with every rewording; [About deviation permits](../explanation/when-to-permit.md) has more on when a permit fits.

Verify again:

```sh
pym verify
```

```text
Miss rate 0.00%, in the green zone.
```

`pym` still makes the red rabbit, gives it the status [`Ignored`](../reference/glossary.md#ignored), and leaves it out of both miss rates. The clear-text log lists only misses, so open the HTML log, `reports/mutation/mutation.html`, and select the red rabbit on line 14 of `lib/coupon.rb`: its details show the status `Ignored` and your reason.

## A name that isn't a language construct's

Let's see what `pym` does with a permit for a name it doesn't know. Misspell the name in the comment:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
# Wrong: StringLitteral isn't the name of a language construct.
   def initialize(code, percent)
-    # pym permit next-line StringLiteral: the message is for developers, and its words aren't a requirement
+    # pym permit next-line StringLitteral: the message is for developers, and its words aren't a requirement
     raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)
```

<!-- SPDX-SnippetEnd -->

Predict what happens to the red rabbit, then verify:

```sh
pym verify
```

`pym` warns about the name, and lists the names it takes:

```text
lib/coupon.rb:15: warning: "StringLitteral" isn't the name of a language construct, so pym leaves it out of this comment. The valid names are ArithmeticOperator, ArrayDeclaration, AssignmentOperator, BlockStatement, BooleanLiteral, CallExpression, ConditionalExpression, EqualityOperator, LogicalOperator, MethodExpression, NullLiteral, NumberLiteral, ObjectLiteral, OptionalChaining, RangeOperator, Regex, StringLiteral, SymbolLiteral, UnaryOperator.
```

The permit doesn't cover the red rabbit now, so your poka-yokes falsely accept it again, and the miss is back:

```text
Miss rate 1.82%, in the green zone.
```

`pym` warns and goes on with the verification, so read the warnings each time you write a permit. Put the name right again:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
   def initialize(code, percent)
-    # pym permit next-line StringLitteral: the message is for developers, and its words aren't a requirement
+    # pym permit next-line StringLiteral: the message is for developers, and its words aren't a requirement
     raise(ArgumentError, "a coupon takes 1 to 100 percent off") unless percent.between?(1, 100)
```

<!-- SPDX-SnippetEnd -->

## Verify only the file you work on

While you work on one file, you can run that file's red rabbits alone through the poka-yokes. With the `-s` flag of [`pym verify`](../reference/pym-command.md#flags-of-pym-verify), you set the [scope](../reference/glossary.md#scope) of one verification on the command line:

```sh
pym verify -s lib/coupon.rb
```

```text
All files  |  0.00 |       0.00 |         16 |         0 |                  0 |             0 |              0 |              0 |
 coupon.rb |  0.00 |       0.00 |         16 |         0 |                  0 |             0 |              0 |              0 |
```

`pym` still ran the green rabbit test with every poka-yoke, and made red rabbits from `lib/coupon.rb` alone. The miss rate is that file's, so verify the whole shop before you count the work done.

## The miss rate with every miss answered

Verify the whole shop once more:

```sh
pym verify
```

```text
All files   |  0.00 |       0.00 |         54 |         0 |                  0 |             0 |              0 |              0 |
 coupon.rb  |  0.00 |       0.00 |         16 |         0 |                  0 |             0 |              0 |              0 |
 invoice.rb |  0.00 |       0.00 |         38 |         0 |                  0 |             0 |              0 |              0 |
```

```text
Miss rate 0.00%, in the green zone.
```

You can now read a miss's entry and answer it: with a stronger poka-yoke, with less code, or, when the team accepts the miss, with a deviation permit and its reason. Next, [verify the poka-yokes of a Rails app](verify-a-rails-app.md).
