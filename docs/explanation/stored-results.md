# About reusing stored results

![Pym, the red rabbit, taps a cracked pillar with a hammer. It is one of four that hold up a stone slab, on which a green crystal glows.](../images/cracked-pillar.webp)

With the [`incremental`](../reference/pym-config-kdl.md#incremental) option on, `pym` stores the result of each [red rabbit](../reference/glossary.md#red-rabbit) that it ran through your [poka-yokes](../reference/glossary.md#poka-yoke) in a [verification](../reference/glossary.md#verification), and in the next verification it can reuse that result in place of running the red rabbit through them again. Reusing a result saves the time the red rabbit would take. It is worth that only while the result is still true: while it is the result your poka-yokes would give that red rabbit if `pym` ran it through them now.

This page is about when a stored result is still true, and why `pym` runs every red rabbit through your poka-yokes again when it can't tell. [How to reuse the results of the last verification](../how-to/reuse-results.md) has the steps, and [The files `pym` reads and writes](../reference/files.md) has where the results are stored.

## What a result is about

A result is the verdict of particular poka-yokes on particular code. It says that these poka-yokes, run by this Ruby, with this one defect in this code, [rejected](../reference/glossary.md#rejected) the red rabbit, [falsely accepted](../reference/glossary.md#falselyaccepted) it, or ran past the time limit. Change the code, the poka-yokes, or the Ruby, and the old verdict is about something that no longer exists.

So `pym` stores only verdicts that your poka-yokes gave: `Rejected`, `FalselyAccepted`, and [`Timeout`](../reference/glossary.md#timeout). A red rabbit with [no controls](../reference/glossary.md#nocontrols), or one [`Ignored`](../reference/glossary.md#ignored) under a [deviation permit](../reference/glossary.md#deviation-permit), never runs through a poka-yoke, so `pym` gives it its status afresh in each verification, at no cost. A red rabbit with [`RuntimeError`](../reference/glossary.md#runtimeerror) isn't stored either. That status says the process that ran its poka-yokes ended for a reason outside their verdict, such as a crash, so `pym` runs that red rabbit through them again in the next verification.

## What a stored result rests on

`pym` stores the results together with a record of what they rest on, and in the next verification it compares that record with what it finds then. A stored result rests on:

- **The files in [scope](../reference/glossary.md#scope).** Every red rabbit is your code with one defect, and its result is about that code. A change to any file in scope, even one far from the red rabbit's line, can change what the code does where the red rabbit is.
- **Every other file that Ruby loaded while your poka-yokes ran.** Your files outside the scope, your test helpers, your gems, and Ruby's library are all code that your poka-yokes ran. Upgrading a gem, or editing `test/test_helper.rb`, can change the verdict on a red rabbit as surely as editing `lib/invoice.rb`.
- **The project's Ruby,** its path and its version, because the same defect can behave differently in another Ruby.
- **The Ruby and the parser that `pym` runs with,** because `pym` parses your code with them to find where to make red rabbits, and another version of either can parse it differently.
- **The options that the results depend on,** such as `scope`, `permit`, the test runner, and the time limits. The options that change only what `pym` writes, or how it ends the verification from its results, don't count: `reporters`, `zone.yellow`, `zone.red`, `andon`, `log-level`, the `dashboard` options, and `open-report`. You can change the zones or `andon` and still reuse every stored result.
- **Your poka-yokes, and what the [green rabbit test](../reference/glossary.md#green-rabbit-test) found:** which poka-yokes there are, whether each passed or was skipped, which red rabbits' code each ran, and which red rabbits are [static](../reference/glossary.md#static-red-rabbit). Each red rabbit's [controls](../reference/glossary.md#controls) come from there.
- **The version of `pym` that stored them,** because another version of `pym` can make red rabbits, or give statuses, by other rules.

Several of these come from the green rabbit test, so `pym` runs the green rabbit test in every verification, whatever it has stored. When nothing on the list has changed, `pym` reuses every stored result in place of running those red rabbits through your poka-yokes. When something has changed, it says what changed, and since which verification, and runs every red rabbit through them again.

## When only poka-yokes changed

The change you make most often while answering a [miss](../reference/glossary.md#miss) is to a poka-yoke: you add an assertion, or implement a poka-yoke for code that had none. Your code hasn't changed, so the verdict on a red rabbit can change only if one of its controls has. `pym` reuses the stored result of each red rabbit whose controls are all unchanged, and runs through your poka-yokes only the red rabbits that a changed poka-yoke reaches, the static red rabbits, and any red rabbit without a stored result. A static red rabbit runs through every poka-yoke, a changed one among them, so its result can't be reused.

`pym` tells changed poka-yokes from unchanged ones by their files, not by their lines: it counts a poka-yoke as changed when any file it rests on has changed. An edit anywhere in a file can change what a poka-yoke elsewhere in it does, as an edited `setup` or `let` does, and adding an RSpec example renumbers the IDs of the examples after it. A Minitest test rests on the files of every test of its class, because a test that a module adds runs with the class's `setup`. An RSpec example rests on its file and on the file of the top-level group it runs in, whose `let`s and hooks it runs with.

In Acme's shop, every poka-yoke is in `test/invoice_test.rb`, so when you add an assertion there, `pym` counts every poka-yoke as changed, and runs every red rabbit with controls through them again. In a project whose poka-yokes are spread over many files, `pym` reuses more: after you add an assertion to `test/discount_test.rb`, it reuses the results of the red rabbits that only the poka-yokes of other files reach.

A file that isn't a poka-yoke's, such as `test/test_helper.rb`, counts with the other loaded files, and a change to it means that every red rabbit runs through your poka-yokes again, since a helper can change what any poka-yoke does.

## What `pym` can't see

`pym` reads the files that Ruby loaded with `require`, and the files that your test runner loaded. It can't see everything that your poka-yokes depend on: a data file that your code or a poka-yoke reads, a template, an environment variable, the contents of a database, a service on the network, or the clock.

It has one check for those. In every verification, it compares what the green rabbit test found with what the stored record says: the poka-yokes whose files didn't change must give the same result as before, and run the same red rabbits' code. If they don't, something that `pym` doesn't read has changed what your poka-yokes do, and `pym` runs every red rabbit through them again. `pym` can't catch a change that leaves every poka-yoke passing, and running the same code, but changes how one of them judges a red rabbit. When you know of such a change, such as new fixture data, set [`force`](../reference/pym-config-kdl.md#force) for one verification: `pym` then runs every red rabbit through your poka-yokes, whatever it stored, and stores the results they give.

## Why `pym` runs every red rabbit again when it can't tell

**Poka-Yoke Mutation** is built to tell the truth: a red rabbit is rejected only when your poka-yokes really ran with it in your code and one failed. A stored result is an earlier verification's verdict, and that verdict is true now only if nothing it rests on has changed. Where `pym` can't show that, a reused result would be a guess in the log, shown as if it were a verdict.

The two possible mistakes don't cost the same. When `pym` runs a red rabbit through your poka-yokes although its stored result still held, the mistake costs time, and you see that time. When `pym` reuses a stored result that no longer holds, it can show a red rabbit as rejected that your poka-yokes now falsely accept: the [miss rate](../reference/glossary.md#miss-rate) comes out lower than the truth, `pym` doesn't pull the [andon](../reference/glossary.md#andon) cord when it should, and nobody takes the [countermeasure](../reference/glossary.md#countermeasure) that the miss calls for. You can't see that mistake in the log. So `pym` takes the cost you can see, and says in one line why it runs every red rabbit again, such as what changed and since when, that nothing was stored yet, that another version of `pym` stored the results, or that it can't read them.

The same rule covers the file itself. The stored results are in your project's folder, where a person or a program can change them. `pym` reuses a stored result only when it is one that a red rabbit of this verification could have given, with the same red rabbit and the same controls.

A tool could reuse more. It could match each red rabbit to one stored before a change to your code, by its place in the code, and reuse its result whenever the line around it looks the same. That would save time after most edits, and every result it reused would rest on the guess that the edit didn't reach that red rabbit. Since any line of your code can change what any other line does, `pym` doesn't make that guess: a change to a file in scope means every red rabbit runs through your poka-yokes again.

## Results that outlast one verification

Two more cases follow from the same rule.

`pym` keeps the stored results of verifications with other options beside the last one, as long as your poka-yokes ran the same code. So you can verify only `lib/invoice.rb` with `-s` while you strengthen its poka-yokes, then verify the whole scope, and go back to the one file without losing the results of either. With `force`, `pym` throws away, in each of those, the results of the red rabbits of the files you verify, since setting it says you doubt them.

When a signal stops a verification, such as Ctrl-C, `pym` stores the results of the red rabbits whose poka-yokes had finished, if it has time to before it ends. The next verification reuses those, since nothing they rest on has changed, and runs the other red rabbits through your poka-yokes.
