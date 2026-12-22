# See red rabbits while you write poka-yokes

![Pym, the red rabbit, perches on a writing desk and marks a scroll with a red pen, while red rabbits no bigger than its letters run along the lines of writing under green check marks.](../images/writing-desk.webp)

In this tutorial, we write a [poka-yoke](../reference/glossary.md#poka-yoke) for a new method of Acme's shop, `Invoice#late_fee`, while Visual Studio Code shows the method's [red rabbits](../reference/glossary.md#red-rabbit) at their lines. Along the way, we meet Stryker Mutator's editor extension and `pym serve stdio`, which the extension starts.

The tutorial builds on [Find the defects your poka-yokes miss](find-what-your-poka-yokes-miss.md), in which you install `pym` and meet a [falsely accepted](../reference/glossary.md#falselyaccepted) red rabbit. You also need Visual Studio Code 1.110 or later. If you get stuck, ask on the [Poka-Yoke Mutation forum](https://forum.setdef.com/c/pym/16).

## Start from the editor folder

Copy the folder [`docs/examples/shop/editor/`](../examples/shop/editor/README.md) of the **Poka-Yoke Mutation** repository to a folder of your own, and open a terminal in your copy. It holds the `Invoice` class in `lib/invoice.rb`, its poka-yokes in `test/invoice_test.rb`, and `pym`'s configuration file.

`late_fee` is at the end of `lib/invoice.rb`. An invoice gets a week of grace after its due day, and once that week has passed, paying costs $5 more:

```ruby
# lib/invoice.rb
class Invoice
  # ... the amounts, the due day, and the other methods of an invoice ...

  # The fee for paying on +day+: $5 once a week of grace after the due day
  # has passed, and 0 until then.
  def late_fee(day)
    (day > due_on + GRACE_DAYS) ? LATE_FEE : 0
  end
end
```

Two poka-yokes in `test/invoice_test.rb` check it, on an invoice due on December 31, 2026: one checks that paying on the due day costs nothing more, and the other that paying on January 8, 2027, after the week of grace, costs $5.

Install the shop's gems, and run its poka-yokes:

```sh
bundle install
bundle exec rake test
```

The last line says that every poka-yoke passed:

```text
7 runs, 7 assertions, 0 failures, 0 errors, 0 skips
```

## Install the editor extension

In Visual Studio Code, open the Extensions view, search for "Stryker Mutation Testing", and install the extension whose publisher is `stryker-mutator`. It is Stryker Mutator's extension, and it talks to `pym` in the Mutation Server Protocol.

The extension starts the program whose path you give it, so it needs the full path of `pym`. On Linux and macOS, print it in your terminal:

```sh
command -v pym
```

On Windows, print it in PowerShell, and take the first line:

```powershell
where.exe pym
```

In your copy of the folder, make a folder named `.vscode`, and in it a file named `settings.json` with these two settings. Put the path that you printed in place of the one shown:

```jsonc
// .vscode/settings.json
{
  "strykerMutator.server.path": "/home/you/.local/share/gem/ruby/4.0.0/bin/pym",
  "strykerMutator.server.args": ["serve", "stdio"]
}
```

`strykerMutator.server.path` is the program that the extension starts, and `strykerMutator.server.args` holds the words that it passes to that program. In JSON, a backslash is written twice, so a Windows path such as `C:\Ruby40-x64\bin\pym` becomes `"C:\\Ruby40-x64\\bin\\pym"`.

## Start `pym` from the editor

People often get stuck at this step, getting the extension to start `pym`, and usually over the path. That is normal, and the Output panel shows what went wrong, as the end of this section says.

In Visual Studio Code, choose **File > Open Folder**, and open your copy of the folder. When Visual Studio Code asks whether you trust the authors of the files in the folder, answer yes: the extension starts `pym`, which runs red rabbits through the shop's poka-yokes, and Visual Studio Code keeps the extension turned off in a folder you don't trust.

The extension starts `pym serve stdio` in the folder and asks `pym` for every red rabbit it would make from the files in its [scope](../reference/glossary.md#scope). Open the Testing view, from the beaker in the Activity Bar. Under the folder's name, Visual Studio Code lists `lib`, then `invoice.rb`, and under it the 41 red rabbits that `pym` would make from `lib/invoice.rb`. Each one has the name of its [language construct](../reference/glossary.md#language-construct) and its place, such as `EqualityOperator (Ln 55, Col 6)`. `pym` hasn't run any of them through your poka-yokes yet.

If the Testing view stays empty, open the Output panel (**View > Output**), and choose **Stryker Mutator** from its list. The extension writes there what it did, and each line that starts with `[Server]` is a line that `pym` printed. A line that says the server process couldn't start, or exited, usually means that `strykerMutator.server.path` isn't the path of `pym`.

## Verify the poka-yokes of the invoice

Open `lib/invoice.rb`. Open the Command Palette (**View > Command Palette**), and run **Stryker Mutator: Run Mutation Tests for File**. The extension offers the same command when you right-click a JavaScript or TypeScript file, but not a Ruby file, so the Command Palette is the way to start it for `lib/invoice.rb`.

`pym` starts a [verification](../reference/glossary.md#verification) of that one file: it runs the [green rabbit test](../reference/glossary.md#green-rabbit-test), then runs each red rabbit through its [controls](../reference/glossary.md#controls). As each red rabbit's result comes in, Visual Studio Code marks it in the Testing view and beside its line in `lib/invoice.rb`. A red rabbit that your poka-yokes [rejected](../reference/glossary.md#rejected) is marked as passed, and a [miss](../reference/glossary.md#miss) is marked as failed.

When the verification ends, 39 red rabbits are marked as passed, and two are marked as failed: an `EqualityOperator (Ln 55, Col 6)`, at the line of `late_fee`, and a `NumberLiteral (Ln 13, Col 16)`, at the line `GRACE_DAYS = 7`. Visual Studio Code shows the first one's message, `EqualityOperator Survived`, under line 55.

The extension writes its messages in Stryker Mutator's words: `Survived` is what **Poka-Yoke Mutation** calls falsely accepted, `Killed` is rejected, and `NoCoverage` is no controls. [Reporters and their logs](../reference/reporters-and-logs.md) lists each status by both names.

## A red rabbit at the end of the week of grace

The message under line 55 shows the line as your code has it and as the red rabbit has it. In the red rabbit, `pym` changed the `>` to `>=`:

```text
day >= due_on + GRACE_DAYS
```

With that change, the invoice gets its late fee a day early. Both poka-yokes of `late_fee` ran line 55 with the red rabbit in your code, and neither failed, so they falsely accepted it. The Test Results panel lists the two of them under "Covered by tests", which is the extension's name for a red rabbit's controls.

The other red rabbit marked as failed is about the week of grace too. In it, `pym` changed `GRACE_DAYS = 7` to `GRACE_DAYS = 0`, so the late fee starts the day after the due day. That line runs once, when `lib/invoice.rb` loads, so `pym` ran the red rabbit through every poka-yoke, and none of them failed.

Before you read on, find the day that would tell `>` from `>=`. The invoice is due on December 31, 2026, and the week of grace ends seven days later.

## Write the poka-yoke that rejects it

The day is January 7, 2027, the last day of the week of grace. With `>`, the invoice has no late fee on that day, and with `>=`, it has one. Add a poka-yoke for that day to `test/invoice_test.rb`, after the poka-yoke for the day after the week of grace, and save the file:

```diff
+++ test/invoice_test.rb
   # Paid after the week of grace, it has a late fee of $5.
   def test_a_late_fee_after_the_week_of_grace
     assert_equal(5_00, @invoice.late_fee(Date.new(2027, 1, 8)))
   end
+
+  # Paid on the last day of the week of grace, it has no late fee yet.
+  def test_no_late_fee_on_the_last_day_of_grace
+    assert_equal(0, @invoice.late_fee(Date.new(2027, 1, 7)))
+  end
 end
```

Go back to `lib/invoice.rb`, and run **Stryker Mutator: Run Mutation Tests for File** again. This time all 41 red rabbits are marked as passed. In the Test Results panel, the entry of the red rabbit at line 55 whose change is `>` to `>=` lists `InvoiceTest#test_no_late_fee_on_the_last_day_of_grace` under "Killed by tests": your new poka-yoke rejected it, and the red rabbit at line 13 too.

You can now write a poka-yoke while Visual Studio Code shows which red rabbits your poka-yokes reject, and find, from a red rabbit they falsely accepted, the case they miss. To set up the extension in a project of your own, see [How to see red rabbits in your editor](../how-to/see-red-rabbits-in-an-editor.md).
