<!-- rake docs:language_constructs writes this page from tasks/language_constructs.yml and the error simulator. Edit those, not this page: a test fails when the page differs from what the task writes. -->

# Language constructs

![Pym, the red rabbit, measures a ruby on a stand with calipers, in front of a shield and a gear, beside a stack of books.](../images/calipers.webp)

A [language construct](glossary.md#language-construct) is a part of your code that Ruby's syntax allows, such as an array literal or a `&&`. `pym` [simulates errors](glossary.md#error) in the 19 language constructs on this page, and each [red rabbit](glossary.md#red-rabbit)'s change lands in one of them.

Each entry's heading is the language construct's name. Write it in a [deviation permit comment](deviation-permit-comments.md) in any case of letters, or in the [`permit`](pym-config-kdl.md#permit) option in the case of letters that the heading shows. [How to grant a deviation permit for red rabbits](../how-to/grant-a-permit.md) has the steps.

Each entry says what the language construct covers in Ruby's syntax, shows the changes that `pym` makes in it, and lists what `pym` leaves alone where you might expect a change. In each table, a row is one red rabbit: a line of code as you wrote it, and the same line in the red rabbit. A red rabbit is your whole code with that one change, so a line that `pym` changes in two ways has two rows.

## `ArithmeticOperator`

The arithmetic operators `+`, `-`, `*`, `/`, and `%`, written between two operands.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `total = subtotal + shipping` | `total = subtotal - shipping` |
| `total = subtotal - discount` | `total = subtotal + discount` |
| `price = unit_price * quantity` | `price = unit_price / quantity` |
| `share = total / payers` | `share = total * payers` |
| `cents = amount % 100` | `cents = amount * 100` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- An operator with a string literal on either side, as in `"=" * 40`.
- An operator written as a method call, as in `subtotal.+(shipping)`.
- Other operators, such as `**`, `<<`, and `&`.

## `ArrayDeclaration`

An array literal in brackets, including the `%w[]` and `%i[]` forms, and a call of `Array.new` with arguments.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `codes = ["SAVE10", "WELCOME"]` | `codes = []` |
| `line_items = []` | `line_items = ["pym was here"]` |
| `codes = %w[SAVE10 WELCOME]` | `codes = []` |
| `slots = Array.new(3, 0)` | `slots = Array.new` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- An array written without brackets, as in `subtotal, discount = 100, 10`.
- A call of `Array.new` with no arguments.

## `AssignmentOperator`

An operator assignment with `+=`, `-=`, `*=`, `/=`, `%=`, `<<=`, `>>=`, `&=`, `|=`, `||=`, or `&&=`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `total += shipping` | `total -= shipping` |
| `total -= discount` | `total += discount` |
| `total *= rate` | `total /= rate` |
| `share /= payers` | `share *= payers` |
| `cents %= 100` | `cents *= 100` |
| `flags <<= 1` | `flags >>= 1` |
| `flags >>= 1` | `flags <<= 1` |
| `mask &= other` | `mask \|= other` |
| `mask \|= other` | `mask &= other` |
| `@total \|\|= subtotal - discount` | `@total &&= subtotal - discount` |
| `valid &&= paid?` | `valid \|\|= paid?` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- An operator assignment other than `||=` and `&&=` whose right side is a string literal, as in `note += "!"`.
- Other operator assignments, such as `**=` and `^=`.

## `BlockStatement`

The body of a method, a block, a lambda, a branch of `if`, `unless`, `case`, or `case` with `in`, a loop, or a `begin`, `rescue`, or `ensure` clause. `pym` replaces the whole body with `nil`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `subtotal - discount` | `nil` |
| `line_items.each { \|item\| sum += item.price }` | `line_items.each { \|item\| nil }` |
| `remind if overdue?(today)` | `nil if overdue?(today)` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- The body of a class, a module, or a singleton class, and the top level of a file.
- A body that holds only `nil`.
- A body that holds only calls of `require`, `require_relative`, `load`, or `autoload`.

## `BooleanLiteral`

The literals `true` and `false`, the keywords `unless` and `until`, and the negations `!` and `not`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `paid = true` | `paid = false` |
| `paid = false` | `paid = true` |
| `remind unless paid?` | `remind if paid?` |
| `remind until paid?` | `remind while paid?` |
| `remind if !paid?` | `remind if paid?` |
| `remind if not paid?` | `remind if paid?` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A check of whether Ruby runs the file as a script, as in `main if __FILE__ == $0`.

## `CallExpression`

A method call, a `yield`, or a `super` with no argument list that is a whole statement: in a body that `BlockStatement` covers, in the body of a class, a module, or a singleton class, or at the top level of a file. `pym` replaces it with `nil`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `send_receipt(customer)` | `nil` |
| `attr_reader :total` | `nil` |
| `yield first_item` | `nil` |
| `yield last_item` | `nil` |
| `super` | `nil` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A `yield` or a `super` whose value is used, as in `total = yield`, and a `super` with an argument list, as in `super(customer)`.
- A call whose value is assigned, as in `receipt = send_receipt(customer)`.
- An attribute write, as in `self.status = :paid`.
- A call of `freeze`, `private`, `protected`, `public`, `module_function`, `private_constant`, `public_constant`, `private_class_method`, or `public_class_method`.
- A call of `require`, `require_relative`, `load`, or `autoload`, and a `sig` block that gives a method's types.
- A call that is the only statement of its body. Replacing it with `nil` is the same change as emptying the body, which `pym` makes once, as a `BlockStatement` red rabbit.
- A call that holds the change of another red rabbit, as in `send_receipt(total + fee)`, where `pym` changes the `+`. The call keeps its red rabbit beside a `SymbolLiteral` change in its arguments, as in `before_save :normalize_email`.

## `ConditionalExpression`

The condition of an `if`, an `unless`, a `while`, an `until`, or a `? :`; an `&&`, an `||`, an `and`, or an `or`; a comparison with `==`, `!=`, `<`, `<=`, `>`, or `>=`; and a pattern match with `in`. A loop's condition becomes only the value that ends the loop at once. A comparison, a pattern match, or one of those four operators that is an operand of an `&&` or an `and` becomes `true`, and one that is an operand of an `||` or an `or` becomes `false`. `pym` also drops each alternative of a pattern written as `A | B`, in a pattern match or in a `case`/`in`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `remind if overdue?(today)` | `remind if true` |
| `remind if overdue?(today)` | `remind if false` |
| `fee = subtotal >= threshold ? 0 : shipping` | `fee = true ? 0 : shipping` |
| `fee = subtotal >= threshold ? 0 : shipping` | `fee = false ? 0 : shipping` |
| `remind while overdue?(today)` | `remind while false` |
| `remind until paid?` | `remind until true` |
| `late = overdue?(today) && subtotal > 0` | `late = true` |
| `late = overdue?(today) && subtotal > 0` | `late = false` |
| `late = overdue?(today) && subtotal > 0` | `late = overdue?(today) && true` |
| `free = member? \|\| subtotal >= threshold` | `free = true` |
| `free = member? \|\| subtotal >= threshold` | `free = false` |
| `free = member? \|\| subtotal >= threshold` | `free = member? \|\| false` |
| `paid = (order.status in :paid \| :shipped)` | `paid = (true)` |
| `paid = (order.status in :paid \| :shipped)` | `paid = (false)` |
| `paid = (order.status in :paid \| :shipped)` | `paid = (order.status in :shipped)` |
| `paid = (order.status in :paid \| :shipped)` | `paid = (order.status in :paid)` |
| `in :paid \| :shipped then remind` | `in :shipped then remind` |
| `in :paid \| :shipped then remind` | `in :paid then remind` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A pattern match that raises when the pattern doesn't match, as in `order => { status: }`, though `pym` drops each alternative of its pattern.
- The literals `true` and `false`, which `BooleanLiteral` covers.
- A check of whether Ruby runs the file as a script, as in `main if __FILE__ == $0`.

## `EqualityOperator`

The comparison operators `<`, `<=`, `>`, `>=`, `==`, and `!=`, and the operator `<=>`, whose operands `pym` swaps.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `discounted = subtotal < threshold` | `discounted = subtotal <= threshold` |
| `discounted = subtotal < threshold` | `discounted = subtotal >= threshold` |
| `discounted = subtotal <= threshold` | `discounted = subtotal < threshold` |
| `discounted = subtotal <= threshold` | `discounted = subtotal > threshold` |
| `discounted = subtotal > threshold` | `discounted = subtotal >= threshold` |
| `discounted = subtotal > threshold` | `discounted = subtotal <= threshold` |
| `discounted = subtotal >= threshold` | `discounted = subtotal > threshold` |
| `discounted = subtotal >= threshold` | `discounted = subtotal < threshold` |
| `settled = status == :paid` | `settled = status != :paid` |
| `open = status != :paid` | `open = status == :paid` |
| `order = subtotal <=> other.subtotal` | `order = other.subtotal <=> subtotal` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- The operator `===`, and the methods `eql?` and `equal?`.
- An operator `<=>` with the same code on both sides.
- A check of whether Ruby runs the file as a script, as in `main if __FILE__ == $0`.

## `LogicalOperator`

The operators `&&`, `||`, `and`, and `or`. Where Ruby would group the operands of an `||` the other way once it becomes `&&`, `pym` adds parentheses.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `late = overdue?(today) && !paid?` | `late = overdue?(today) \|\| !paid?` |
| `free = member? \|\| subtotal >= threshold` | `free = member? && subtotal >= threshold` |
| `paid? and send_receipt(customer)` | `paid? or send_receipt(customer)` |
| `paid? or remind` | `paid? and remind` |
| `free = member? \|\| coupon? \|\| subtotal >= threshold` | `free = (member? \|\| coupon?) && subtotal >= threshold` |
| `free = member? \|\| coupon? \|\| subtotal >= threshold` | `free = member? && coupon? \|\| subtotal >= threshold` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A check of whether Ruby runs the file as a script, as in `main if __FILE__ == $0`.

## `MethodExpression`

A call, with a receiver, of a method in the table: `pym` swaps it for its counterpart, or removes the call and keeps its receiver. `pym` matches the method by its name alone, whatever the receiver's class.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `value.first` | `value.last` |
| `value.last` | `value.first` |
| `value.min` | `value.max` |
| `value.max` | `value.min` |
| `value.min_by` | `value.max_by` |
| `value.max_by` | `value.min_by` |
| `value.start_with?` | `value.end_with?` |
| `value.end_with?` | `value.start_with?` |
| `value.upcase` | `value.downcase` |
| `value.downcase` | `value.upcase` |
| `value.upcase!` | `value.downcase!` |
| `value.downcase!` | `value.upcase!` |
| `value.lstrip` | `value.rstrip` |
| `value.rstrip` | `value.lstrip` |
| `value.lstrip!` | `value.rstrip!` |
| `value.rstrip!` | `value.lstrip!` |
| `value.ljust` | `value.rjust` |
| `value.rjust` | `value.ljust` |
| `value.sub` | `value.gsub` |
| `value.gsub` | `value.sub` |
| `value.sub!` | `value.gsub!` |
| `value.gsub!` | `value.sub!` |
| `value.all?` | `value.any?` |
| `value.any?` | `value.all?` |
| `value.take` | `value.drop` |
| `value.drop` | `value.take` |
| `value.take_while` | `value.drop_while` |
| `value.drop_while` | `value.take_while` |
| `value.index` | `value.rindex` |
| `value.rindex` | `value.index` |
| `value.push` | `value.unshift` |
| `value.unshift` | `value.push` |
| `value.pop` | `value.shift` |
| `value.shift` | `value.pop` |
| `value.ceil` | `value.floor` |
| `value.floor` | `value.ceil` |
| `value.even?` | `value.odd?` |
| `value.odd?` | `value.even?` |
| `value.positive?` | `value.negative?` |
| `value.negative?` | `value.positive?` |
| `value.select` | `value.reject` |
| `value.filter` | `value.reject` |
| `value.select!` | `value.reject!` |
| `value.reject` | `value.select` |
| `value.reject!` | `value.select!` |
| `value.sort` | `value` |
| `value.sort!` | `value` |
| `value.sort_by` | `value` |
| `value.sort_by!` | `value` |
| `value.reverse` | `value` |
| `value.reverse!` | `value` |
| `value.uniq` | `value` |
| `value.uniq!` | `value` |
| `value.compact` | `value` |
| `value.compact!` | `value` |
| `value.flatten` | `value` |
| `value.flatten!` | `value` |
| `value.strip` | `value` |
| `value.strip!` | `value` |
| `value.chomp` | `value` |
| `value.chomp!` | `value` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A call with no receiver, as in `first` in a class that defines it.

## `NullLiteral`

The literal `nil`. `pym` replaces it with the string `"pym was here!"`, the filler that `StringLiteral` also uses.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `@coupon = nil` | `@coupon = "pym was here!"` |
| `pay(invoice, coupon: nil)` | `pay(invoice, coupon: "pym was here!")` |
| `return nil if invoice.paid?` | `return "pym was here!" if invoice.paid?` |
| `when nil then 0` | `when "pym was here!" then 0` |

<!-- SPDX-SnippetEnd -->

## `NumberLiteral`

An integer, a float, a rational, or an imaginary literal, with its sign. `pym` replaces a number other than zero with a zero of the same kind, such as `0`, `0.0`, or `0r`, and a zero with a one, such as `1`, `1.0`, or `1r`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `retries = 3` | `retries = 0` |
| `first_item = line_items[0]` | `first_item = line_items[1]` |
| `rate = 0.1` | `rate = 0.0` |
| `discount = 0.0` | `discount = 1.0` |
| `half = 0.5r` | `half = 0r` |
| `parts = code.split(":", -1)` | `parts = code.split(":", 0)` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- The keyword `__LINE__`.
- A check of whether Ruby runs the file as a script, as in `main if __FILE__ == $0 && ARGV.size > 1`.

## `ObjectLiteral`

A hash literal in braces that isn't empty.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `rates = { "SAVE10" => 0.1, "WELCOME" => 0.05 }` | `rates = {}` |
| `rates = { save10: 0.1 }` | `rates = {}` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- An empty hash, `{}`.
- Keyword arguments written without braces, as in `Discount.new(rate: 0.1)`.

## `OptionalChaining`

The safe navigation operator `&.`, which `pym` replaces with `.`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `email = customer&.email` | `email = customer.email` |
| `customer&.email \|\|= default_email` | `customer.email \|\|= default_email` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- An `&.` after a receiver that can't be `nil`, such as `self` or a literal.

## `RangeOperator`

A range with an end, written with `..` or `...`, and a flip-flop: a range with an end that is the condition of an `if`, an `unless`, a `while`, an `until`, or a `? :`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `first_items = line_items[0..2]` | `first_items = line_items[0...2]` |
| `first_items = line_items[0...2]` | `first_items = line_items[0..2]` |
| `on_time = (..due_on).cover?(today)` | `on_time = (...due_on).cover?(today)` |
| `show(invoice) if (invoice.id == first_id)..(invoice.id == last_id)` | `show(invoice) if (invoice.id == first_id)...(invoice.id == last_id)` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A range without an end, as in `line_items[1..]`.

## `Regex`

A regular expression literal, and a string literal given as the first argument of `Regexp.new`. `pym` changes one part of the pattern: it removes an anchor, or turns `^` into `\A` and `$` into `\z`; it negates a character class, a shorthand such as `\d`, a property such as `\p{Alpha}`, or a lookahead or lookbehind; or it removes a quantifier. `pym` keeps a change only when Ruby can compile the changed pattern.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `valid = code.match?(/\A[A-Z]+\d{2}\z/)` | `valid = code.match?(/[A-Z]+\d{2}\z/)` |
| `valid = code.match?(/\A[A-Z]+\d{2}\z/)` | `valid = code.match?(/\A[^A-Z]+\d{2}\z/)` |
| `valid = code.match?(/\A[A-Z]+\d{2}\z/)` | `valid = code.match?(/\A[A-Z]\d{2}\z/)` |
| `valid = code.match?(/\A[A-Z]+\d{2}\z/)` | `valid = code.match?(/\A[A-Z]+\D{2}\z/)` |
| `valid = code.match?(/\A[A-Z]+\d{2}\z/)` | `valid = code.match?(/\A[A-Z]+\d\z/)` |
| `valid = code.match?(/\A[A-Z]+\d{2}\z/)` | `valid = code.match?(/\A[A-Z]+\d{2}/)` |
| `saving = code =~ /^SAVE/` | `saving = code =~ /SAVE/` |
| `saving = code =~ /^SAVE/` | `saving = code =~ /\ASAVE/` |
| `saving = code.match?(/SAVE$/)` | `saving = code.match?(/SAVE/)` |
| `saving = code.match?(/SAVE$/)` | `saving = code.match?(/SAVE\z/)` |
| `letters = code.match?(/\p{Alpha}\s/)` | `letters = code.match?(/\P{Alpha}\s/)` |
| `letters = code.match?(/\p{Alpha}\s/)` | `letters = code.match?(/\p{Alpha}\S/)` |
| `saving = code.match?(/(?<=SAVE)\d/)` | `saving = code.match?(/(?<!SAVE)\d/)` |
| `saving = code.match?(/(?<=SAVE)\d/)` | `saving = code.match?(/(?<=SAVE)\D/)` |
| `pattern = Regexp.new("SAVE\\d+")` | `pattern = Regexp.new("SAVE\\D+")` |
| `pattern = Regexp.new("SAVE\\d+")` | `pattern = Regexp.new("SAVE\\d")` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A pattern with interpolation, as in `/#{prefix}\d/`.

## `StringLiteral`

A string literal, in quotes, as a heredoc, or as adjacent literals, and a string written as a hash key with `=>`. `pym` replaces a string that has interpolation as a whole.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `note = "Thank you for your order."` | `note = ""` |
| `note = ""` | `note = "pym was here!"` |
| `label = "Total: #{format("%.2f", total)}"` | `label = ""` |
| `rates = { "SAVE10" => 0.1 }` | `rates = { "" => 0.1 }` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- The words of `%w[]` and `%W[]`.
- The argument of `require`, `require_relative`, `load`, or `autoload`.
- A plain string given first to `Regexp.new`, whose pattern `Regex` covers.
- A symbol, as in `:"SAVE10"`.

## `SymbolLiteral`

A symbol, such as `:paid`, `:"paid in full"`, or `%s(paid)`, and a symbol written as a hash key or a keyword name, such as `status:`, as a word of `%i[]` or `%I[]`, or as a name in `alias` or `undef`. `pym` replaces it with `:pym_was_here`, spelled to fit where it stands: `pym_was_here:` for a key or a keyword name, and the bare word `pym_was_here` in `%i[]`, `%I[]`, `alias`, and `undef`. A key that stands for its value keeps the value, so `{ total: }` becomes `{ pym_was_here: total }`. A name keeps its kind, as a mistake in it would: `:@total` becomes `:@pym_was_here`, `:@@total` becomes `:@@pym_was_here`, `:$total` becomes `:$pym_was_here`, and `:Total` becomes `:PymWasHere`.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `self.status = :paid` | `self.status = :pym_was_here` |
| `reminder = { invoice_id: id, due_on: }` | `reminder = { pym_was_here: id, due_on: }` |
| `reminder = { invoice_id: id, due_on: }` | `reminder = { invoice_id: id, pym_was_here: due_on }` |
| `notify(customer, via: :email)` | `notify(customer, pym_was_here: :email)` |
| `notify(customer, via: :email)` | `notify(customer, via: :pym_was_here)` |
| `before_save :normalize_email` | `before_save :pym_was_here` |
| `prices = line_items.map(&:price)` | `prices = line_items.map(&:pym_was_here)` |
| `closed = %i[paid void]` | `closed = %i[pym_was_here void]` |
| `closed = %i[paid void]` | `closed = %i[paid pym_was_here]` |
| `alias_method :amount, :total` | `alias_method :pym_was_here, :total` |
| `paid = (invoice in { status: :paid })` | `paid = (invoice in { pym_was_here: :paid })` |
| `paid = (invoice in { status: :paid })` | `paid = (invoice in { status: :pym_was_here })` |
| `total = instance_variable_get(:@total)` | `total = instance_variable_get(:@pym_was_here)` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A symbol that is already what the red rabbit would write, such as `:pym_was_here` or `:@pym_was_here`, whose red rabbit would be your code unchanged.
- A name that has to be defined already where Ruby reads it as the file loads, so that any other name raises `NameError` there: an argument of `private`, `protected`, `public`, `module_function`, `private_class_method`, `public_class_method`, `private_constant`, `public_constant`, `undef_method`, or `remove_method`, the old name in `alias` or `alias_method`, and a name in `undef`, in the body of a class, a module, or a singleton class, or at the top level of a file. In a method or a block, these names get their red rabbits.
- A keyword parameter of a method, as in `def add(price, quantity: 1)`.

## `UnaryOperator`

The prefix operators `-`, `+`, and `~` before an operand, and the sign of a number literal.

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

| Original | Red rabbit |
| - | - |
| `credit = -discount` | `credit = discount` |
| `amount = +discount` | `amount = -discount` |
| `inverse = ~flags` | `inverse = flags` |
| `rate = -0.1` | `rate = 0.1` |
| `rate = +0.1` | `rate = -0.1` |

<!-- SPDX-SnippetEnd -->

What `pym` leaves alone:

- A zero with a sign, as in `-0` or `-0.0`.
- A `-` or `+` before a string literal, as in `-"SAVE10"`, which freezes or unfreezes the string.
- The negation `!`, which `BooleanLiteral` covers.
