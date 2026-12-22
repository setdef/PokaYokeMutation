# How to deal with red rabbits with `RuntimeError` or `CompileError`

![Pym, the red rabbit, crouches on a stalled sorting machine and peers into its open hatch. A red ball is stuck halfway down the chute, and both baskets under it are empty.](../images/jammed-chute.webp)

This guide starts from the log of a [verification](../reference/glossary.md#verification) with [red rabbits](../reference/glossary.md#red-rabbit) counted under `# RuntimeError` or `# CompileError`, and ends with the cause of each found: something in your code, your [poka-yokes](../reference/glossary.md#poka-yoke), or the machine that ended their process, or a bug to report.

A red rabbit with [`RuntimeError`](../reference/glossary.md#runtimeerror) or [`CompileError`](../reference/glossary.md#compileerror) is in neither [miss rate](../reference/glossary.md#miss-rate): none of your poka-yokes rejected it or falsely accepted it, so it is no evidence of how well they detect defects. [Statuses, counts, and miss rates](../reference/statuses-counts-and-miss-rates.md) has the rule for each status.

## Find the red rabbits and their reasons

The clear-text log has a column for each of these statuses in its table, but doesn't list these red rabbits. In this table, from a verification of `lib/invoice_command.rb` in Acme's shop, one red rabbit has `RuntimeError`, and the miss rate, 37.50%, is 3 misses out of the other eight:

```text
File                | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
--------------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files           | 37.50 |      16.67 |          5 |         0 |                  1 |             2 |              0 |              1 |
 invoice_command.rb | 37.50 |      16.67 |          5 |         0 |                  1 |             2 |              0 |              1 |
```

To see which red rabbit it is, and why, open the HTML log, `reports/mutation/mutation.html`, and choose the red rabbit marked `RuntimeError`: its details show "Reason for the RuntimeError status". Or add the `json` reporter, which writes each red rabbit to `reports/mutation/mutation.json` with its status and its `statusReason`:

```sh
pym verify --reporters clear-text,progress,html,json
```

The JSON log's names come from the schema that Stryker's tools share, so a red rabbit's [controls](../reference/glossary.md#controls) are its `coveredBy` and its language construct is its `mutatorName`. Here is the red rabbit from that table:

```json
{
  "id": "5",
  "mutatorName": "ConditionalExpression",
  "replacement": "true",
  "location": {
    "start": {
      "line": 13,
      "column": 53
    },
    "end": {
      "line": 13,
      "column": 79
    }
  },
  "status": "RuntimeError",
  "statusReason": "SystemExit: acme: the invoice has no line items\nacme: the invoice has no line items",
  "coveredBy": [
    "InvoiceCommandTest#test_prints_the_subtotal"
  ],
  "testsCompleted": 0,
  "duration": 39.15399988181889,
  "static": false
}
```

[Reporters and their logs](../reference/reporters-and-logs.md) describes each log, and [The files `pym` reads and writes](../reference/files.md) their paths.

## Read the reason for a `RuntimeError`

`pym` gives a red rabbit `RuntimeError` when no control failed and none ran past the time limit, but the [process](../reference/processes.md) that ran the red rabbit through its controls didn't finish them all and exit with status 0. The reason starts with one of these, and then has the last lines that the process wrote to standard error:

- **An error that the process raised and didn't rescue,** with its class and message, as `SystemExit: acme: the invoice has no line items` in the example.
- **How the process ended,** in the form "The red rabbit test's process exited with status *N* after *K* of the red rabbit's *M* controls finished, while *P* ran." or "The red rabbit test's process was ended by signal *S* after ...". *P* is the poka-yoke that was running.
- **"The red rabbit test's process didn't start a poka-yoke within 300 seconds, so pym can't tell whether a control rejects the red rabbit."**

Then go to the section for the cause: [Your code exits the process](#your-code-exits-the-process), [The process crashed or was ended](#the-process-crashed-or-was-ended), or [Processes collided](#processes-collided). When the reason doesn't show the cause, [reproduce the red rabbit by hand](#reproduce-a-red-rabbit-by-hand).

## Your code exits the process

A reason that starts with `SystemExit`, or a process that "exited with status" while a poka-yoke ran, usually means that, with the red rabbit's defect, your code called `exit` or `abort`. Ruby's `exit` and `abort` end the whole process, and the poka-yoke that was running never gets to fail, so `pym` can't learn whether your poka-yokes detect that defect.

In the example, Acme's shop has a command that prints an invoice's subtotal, and its one poka-yoke, `InvoiceCommandTest#test_prints_the_subtotal` in `test/invoice_command_test.rb`, checks the subtotal it prints for an invoice with one line item. The red rabbit has `true` in place of the condition before `abort`, so the command aborts for every invoice:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```ruby
# lib/invoice_command.rb
# frozen_string_literal: true

require_relative "invoice"

class InvoiceCommand
  def initialize(invoice, out)
    @invoice = invoice
    @out = out
  end

  # Prints the invoice's subtotal to out.
  def call
    abort("acme: the invoice has no line items") if @invoice.line_items.empty?

    @out.puts(format("Subtotal: %.2f", @invoice.subtotal_cents / 100.0))
  end
end
```

<!-- SPDX-SnippetEnd -->

Raise an error in the code that your poka-yokes run, and leave the exit to the executable that starts the program, such as a script in `bin/` that rescues the error and calls `abort` with its message. With the defect, the error then reaches the poka-yoke, which fails, and so rejects the red rabbit. In `lib/invoice_command.rb`, the change is this:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
 class InvoiceCommand
+  class EmptyInvoice < StandardError; end
+
   def initialize(invoice, out)
     @invoice = invoice
     @out = out
   end

-  # Prints the invoice's subtotal to out.
+  # Prints the invoice's subtotal to out, or raises EmptyInvoice for an invoice with no line items.
   def call
-    abort("acme: the invoice has no line items") if @invoice.line_items.empty?
+    raise(EmptyInvoice, "acme: the invoice has no line items") if @invoice.line_items.empty?
```

<!-- SPDX-SnippetEnd -->

Run `pym verify` again: the table has that red rabbit under `# rejected`, and 0 under `# RuntimeError`.

## The process crashed or was ended

When the reason says that the process "was ended by signal", look up the signal:

- `SEGV`, `BUS`, or `ABRT`: Ruby or a gem's native extension crashed. The end of standard error usually holds Ruby's crash report.
- `KILL`: something outside the process ended it, such as the system when it ran short of memory.
- `TERM` or `INT`: something outside the process stopped it, such as a CI service that cancels a job, or a person who pressed Ctrl-C.

A signal from outside the process is no evidence about your code, and in the next verification the red rabbit can get another status. With [`incremental`](../reference/pym-config-kdl.md#incremental) on, `pym` doesn't store a result with `RuntimeError`, so it runs that red rabbit through your poka-yokes again in the next verification; [About reusing stored results](../explanation/stored-results.md) says why.

For a crash, put the red rabbit in your code by hand, as [Reproduce a red rabbit by hand](#reproduce-a-red-rabbit-by-hand) shows. A crash that happens there too is a bug in Ruby or in the gem whose extension crashed, not in your poka-yokes: report it to that project.

## Processes collided

`pym` runs several red rabbits through your poka-yokes at once, each in a separate process. Poka-yokes that share a database, a port, or a folder can make another process's poka-yokes crash, exit, or wait, and then a red rabbit gets `RuntimeError` for a reason outside your code. Which red rabbits a collision hits changes from one verification to the next, as the processes run in a different order, so the same red rabbit can have another status the next time.

Run the verification again with [`concurrency`](../reference/pym-config-kdl.md#concurrency) set to 1. If the red rabbits with `RuntimeError` get other statuses then, give each process a resource of its own, as [How to give each process its own database, port, or files](keep-processes-apart.md) shows. [The processes that run your poka-yokes](../reference/processes.md) describes what each process gets.

## Reproduce a red rabbit by hand

When the reason doesn't show the cause, as when the process didn't start a poka-yoke within 300 seconds, check whether the red rabbit's defect causes it outside `pym`:

1. In your code, at the file and line of the red rabbit, make the change in its `replacement` (in the HTML log, its `+` line).
2. Run the red rabbit's controls, its `coveredBy` in the JSON log, with your test runner.
3. Undo the change, for example with `git restore` on the file.

For the red rabbit in the example, with `if true` in line 13 of `lib/invoice_command.rb`, run its control with Minitest:

```sh
bundle exec ruby test/invoice_command_test.rb -n InvoiceCommandTest#test_prints_the_subtotal
```

Minitest prints its run options and `# Running:`, then the message of `abort`, `acme: the invoice has no line items`, and exits with status 1. It doesn't print a summary of the poka-yokes, because the process ended before Minitest could write one.

If your poka-yokes end the same way by hand, the cause is in your code or your poka-yokes: see [Your code exits the process](#your-code-exits-the-process) and [The process crashed or was ended](#the-process-crashed-or-was-ended). If they finish, with a failure or without, and the red rabbit has `RuntimeError` again in the next verification with `concurrency` set to 1, the difference is in how `pym` runs them: report it as a bug, as [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md) says, with the red rabbit's entry from the JSON log and what your test runner printed.

## A red rabbit with `CompileError`

`pym` gives a red rabbit `CompileError` when Ruby can't parse your code with the red rabbit's change in it. Your code parses, or `pym` would have stopped with status 2, so the change itself is what Ruby can't parse at that place. `pym` can't build such a red rabbit into your code, so it doesn't run it through your poka-yokes, and its entry in the JSON log has no `statusReason`.

Nothing in your code or your poka-yokes needs to change. Report the red rabbit on the forum, as [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md) says for a bug, with the line of your code, the red rabbit's `mutatorName`, and its `replacement`, so that `pym` can stop making it.
