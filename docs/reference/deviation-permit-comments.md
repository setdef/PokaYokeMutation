# Deviation permit comments

![Pym, the red rabbit, lifts a wooden stencil frame from a scroll. The lines that the frame covered are clean, and red ink smudges the lines around them.](../images/stencil-frame.webp)

A [deviation permit](glossary.md#deviation-permit) comment is a Ruby comment, in a file of the [scope](glossary.md#scope), or in an ERB template's tag, with which you exempt [red rabbits](glossary.md#red-rabbit) from the [verification](glossary.md#verification). `pym` reads these comments in each file as it makes the file's red rabbits. It still makes each red rabbit that a permit comment covers, gives it the status [`Ignored`](glossary.md#ignored) with the comment's reason, and doesn't run it through your [poka-yokes](glossary.md#poka-yoke). What an `Ignored` red rabbit counts for is on [Statuses, counts, and miss rates](statuses-counts-and-miss-rates.md).

This page has the grammar of the comments. To permit a [language construct](glossary.md#language-construct) in every file, use the [`permit`](pym-config-kdl.md#permit) option instead. [How to grant a deviation permit for red rabbits](../how-to/grant-a-permit.md) has the steps and the choice between the two, and [About deviation permits](../explanation/when-to-permit.md) has when to grant one.

## The forms

```text
# pym permit NAMES: REASON
# pym permit next-line NAMES: REASON
# pym end permit NAMES
# pym end permit next-line NAMES
```

`NAMES` is a list of language constructs' names, or `all`. `: REASON` is optional. A comment whose text doesn't start with one of these forms, spaced as [Spacing, and comments that `pym` reads as ordinary comments](#spacing-and-comments-that-pym-reads-as-ordinary-comments) has it, is an ordinary comment.

## `# pym permit`

**Form.** `# pym permit NAMES` or `# pym permit NAMES: REASON`.

**What it covers.** Every red rabbit whose language construct the comment lists and whose change starts on the comment's line or on any line after it, to the end of the file. A comment at the end of a line of code covers that line too.

**What `pym` does.** Gives each red rabbit that the comment covers the status `Ignored`, with the comment's [reason](#the-reason). From the line of a later [`# pym end permit`](#-pym-end-permit) that lists the same language construct, `pym` ends the permit.

**Example.** The rest of a file of Acme's shop, from the comment on, holds messages for people to read, and the team decided to accept the red rabbits that change their words:

```ruby
# pym permit StringLiteral: messages for people, which no code reads
OVERDUE_MESSAGE = "This invoice is overdue.".freeze
PAID_MESSAGE = "Thank you for your payment.".freeze
```

## `# pym permit next-line`

**Form.** `# pym permit next-line NAMES` or `# pym permit next-line NAMES: REASON`.

**What it covers.** Every red rabbit whose language construct the comment lists and whose change starts on the next line that holds code. To find that line, `pym` skips blank lines, lines that hold only a comment, and `=begin` and `=end` block comments. The comment covers that one line only:

- A red rabbit whose change starts on that line and goes on over the lines after it, such as an array literal written over several lines, is covered.
- A comment at the end of a line of code covers the next line that holds code, not the line it's on.
- When no line after the comment holds code before the end of the file or `__END__`, the comment covers nothing.

**What `pym` does.** Gives each red rabbit that the comment covers the status `Ignored`, with the comment's [reason](#the-reason).

**Example.** `Invoice#to_s` in `lib/invoice.rb` builds a label for people to read, and the team decided to accept the red rabbits that change its words:

```ruby
class Invoice
  # The invoice's label, for people to read.
  def to_s
    # pym permit next-line StringLiteral: the label is for people, not for code
    "Invoice for #{total}"
  end
end
```

A `next-line` comment covers the next line that holds code and no other, so a comment above a method's `def` covers the `def` line, and none of the method's body:

```text
# Wrong: this covers the `def to_s` line only, not the string inside
# pym permit next-line StringLiteral: the label is for people, not for code
def to_s
  "Invoice for #{total}"
end
```

## `# pym end permit`

**Form.** `# pym end permit NAMES`.

**What it covers.** Every red rabbit whose language construct the comment lists and whose change starts on the comment's line or on any line after it, to the end of the file.

**What `pym` does.** Ends the permits of the language constructs that the comment lists, from its line on. `pym` makes their red rabbits there and runs them through your poka-yokes as usual. Where several permit comments cover one red rabbit, `pym` follows the comment latest in the file, so a `# pym permit` after a `# pym end permit` permits those red rabbits again.

- The permits of the language constructs that an `end permit` comment doesn't list stay in place.
- An `end permit` comment doesn't end a permit that you grant with the [`permit`](pym-config-kdl.md#permit) option: a red rabbit whose language construct the option lists stays `Ignored`, with the option's reason.
- Don't write a reason after an `end permit` comment's names. `pym` ignores it.

**Example.** The red rabbits that change a message are permitted, and those that change the invoice number's format after it, which other code parses, run through your poka-yokes again:

```ruby
# pym permit StringLiteral: messages for people, which no code reads
REMINDER_MESSAGE = "Your invoice is due soon.".freeze
# pym end permit StringLiteral

NUMBER_FORMAT = "INV-%06d".freeze
```

## `# pym end permit next-line`

**Form.** `# pym end permit next-line NAMES`.

**What it covers.** Every red rabbit whose language construct the comment lists and whose change starts on the next line that holds code, which `pym` finds as for [`# pym permit next-line`](#-pym-permit-next-line).

**What `pym` does.** Runs those red rabbits through your poka-yokes as usual, on that one line. On the lines after it, the permit stays in place.

**Example.** After the first comment, every red rabbit whose language construct is `StringLiteral` is permitted, except those on the line of the credit note number's format, which other code parses:

```ruby
# pym permit StringLiteral: messages for people, which no code reads
# pym end permit next-line StringLiteral
CREDIT_NOTE_FORMAT = "CN-%06d".freeze
LATE_FEE_MESSAGE = "A late fee applies to this invoice.".freeze
```

## Names and `all`

- `NAMES` is one name, or several separated by commas, with or without spaces around each comma.
- Each name is a language construct's name, as [Language constructs](language-constructs.md) has them, such as `EqualityOperator` or `StringLiteral`.
- `all` stands for every language construct.
- `pym` matches names and `all` in any case of letters: `stringliteral` and `ALL` work.
- `pym` leaves out of the comment a name that isn't a language construct's, and prints a warning on standard error, with the file and the comment's line, once for each such name in the comment.
- An empty name, between two commas or after a last comma, is a name that isn't a language construct's.
- The rest of the comment applies.
- A comment left with no language construct's name covers nothing.

The warning that `pym verify` printed for a misspelled name in `lib/invoice.rb`:

```text
lib/invoice.rb:23: warning: "StringLitteral" isn't the name of a language construct, so pym leaves it out of this comment. The valid names are ArithmeticOperator, ArrayDeclaration, AssignmentOperator, BlockStatement, BooleanLiteral, CallExpression, ConditionalExpression, EqualityOperator, LogicalOperator, MethodExpression, NullLiteral, NumberLiteral, ObjectLiteral, OptionalChaining, RangeOperator, Regex, StringLiteral, SymbolLiteral, UnaryOperator.
```

## The reason

- The reason is the text after a colon that follows the names directly, such as `: the label is for people, not for code`.
- `pym` trims the spaces around the reason.
- A reason may hold more colons: in `: see: the ticket`, the reason is `see: the ticket`.
- For a `# pym permit` comment with no reason, or with only spaces after its colon, `pym` gives its red rabbits the reason `Ignored under a deviation permit comment that doesn't have a reason.`
- `pym` ignores anything after the names that doesn't start with a colon, and gives the comment's red rabbits the reason `Ignored under a deviation permit comment that doesn't have a reason.` In `# pym permit StringLiteral (labels): for people`, the reason is `Ignored under a deviation permit comment that doesn't have a reason.`
- A red rabbit that a permit comment and the `permit` option both cover gets the comment's reason.
- `pym` writes the reason in the [JSON log](reporters-and-logs.md#json), as the red rabbit's `statusReason`.

## Spacing, and comments that `pym` reads as ordinary comments

`pym` reads a comment as a permit only when its text starts with a form, written this way:

- Write at most one space or one tab between `#` and `pym`. `#pym permit all` is a permit comment, and `#  pym permit all`, with two spaces, is an ordinary comment.
- Write nothing else between `#` and `pym`: `# See pym permit all` is an ordinary comment.
- Write `pym`, `permit`, `end`, and `next-line` in lowercase.
- Write exactly one space between `pym` and `permit`, between `end` and `permit`, and before `next-line`. `# pym  permit all` and `# pym endpermit all` are ordinary comments.
- Write `next-line` with its hyphen. In `# pym permit next line StringLiteral`, `pym` reads `next line StringLiteral` as one name, which isn't a language construct's, and prints the warning in [Names and `all`](#names-and-all).
- Write at least one name. `# pym permit` and `# pym end permit` alone are ordinary comments. In `# pym permit next-line` with no names, `pym` reads `next` as a name, and prints the warning.

In a Ruby file, `pym` reads only Ruby's `#` comments in code. A `# pym permit` inside a string or a heredoc, inside an `=begin` and `=end` block comment, or after `__END__` is text, and `pym` doesn't read it as a permit.

## In an ERB template

In an ERB template, write a permit comment in a comment tag, `<%#`, or as a Ruby comment in a Ruby tag, `<%`. Both have the forms, names, reason, and spacing of a comment in a Ruby file, and each covers lines of the template:

- A `next-line` comment covers the next line that holds a Ruby tag, and skips the lines of text before it.
- A comment without `next-line` covers the rest of the template, or the lines up to a `# pym end permit` comment that lists the same language construct.
- The warning for a name that isn't a language construct's has the template's path and the comment's line, as for a Ruby file.

**Example.** A receipt of Acme's shop, in `lib/receipts/receipt.text.erb`. The comment covers line 3, the next line with a Ruby tag, and not the heading on line 2:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```erb
<%# pym permit next-line all: the receipt is for people, and no program reads it %>
<h1>Receipt</h1>
Invoice total: <%= invoice.total %>
```

<!-- SPDX-SnippetEnd -->

**Example.** A permit as a Ruby comment in a Ruby tag, which covers the words of the heading, and a comment tag that ends it, so that the red rabbits of the thanks run through your poka-yokes as usual:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```erb
<% # pym permit StringLiteral: words for people %>
<h1><%= "Receipt" %></h1>
<%# pym end permit StringLiteral %>
<p><%= "Thank you" %></p>
```

<!-- SPDX-SnippetEnd -->
