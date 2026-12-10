# About Poka-Yoke Mutation's use of the Ubiquitous Language of Lean

![Pym, the red rabbit, kneels at the edge of a raked gravel garden and sets down a red stone, with a torii gate in the distance and a tea bowl and whisk on a tray beside it.](../images/zen-garden.webp)

In **Poka-Yoke Mutation**, the words are [poka-yokes](../reference/glossary.md#poka-yoke), [red rabbits](../reference/glossary.md#red-rabbit), [misses](../reference/glossary.md#miss), and the [andon](../reference/glossary.md#andon) cord. In mutation testing, the field Poka-Yoke Mutation works in, the words are "tests", "mutants" that are killed or survive, and "thresholds" on a score. The reasons for Lean's words are in what `pym` does: factories already do the same work, and have words for it.

[Poka-Yoke Mutation for those coming from Stryker Mutator](../reference/coming-from-stryker-mutator.md) lists each term beside its counterpart, and the [Glossary](../reference/glossary.md) has each term's definition.

## A factory already verifies its poka-yokes

In a factory, a poka-yoke is a device that prevents a mistake or detects it at once, such as a sensor that checks each plastic part for its metal clip. A device like that can stop working while the line runs on. ease.io imagines a plant where a foil wrapper stuffed into a sensor's fixture makes the machine pass every part, and the plant finds out from its customers' complaints. Art Smalley warns, in Art of Lean's glossary, that a poka-yoke that doesn't catch the error is worse than none, because "it creates false confidence".

So factories verify their poka-yokes. At a set time, often the start of a shift, an operator runs a red rabbit, a part with a known [defect](../reference/glossary.md#defect), through the machine, to see whether the machine rejects it. Smalley puts it in one line: "Test the device by deliberately introducing the error it is supposed to catch." Quality writers call this [error-proofing verification](../reference/glossary.md#error-proofing-verification).

Your automated tests are poka-yokes in the same sense: each is a check that should reject code with a defect. Like the sensor, a poka-yoke can pass while it checks less than it seems to. In Acme's shop, `Invoice` gives a discount once the subtotal reaches a threshold. Suppose the poka-yokes in `test/invoice_test.rb` check a subtotal well above the threshold and one well below it. Change the `>=` at the threshold to `>`, and every one of them still passes, while the code now charges a customer whose subtotal equals the threshold the full price.

`pym` does what the operator does. It makes red rabbits, each your code with one known defect, and runs each through your poka-yokes to learn whether one of them rejects it. The work already has a name and a vocabulary, so Poka-Yoke Mutation uses them, and each word keeps its meaning: a reader who looks up "red rabbit test" finds a description of what `pym` does.

## Quality at the source

In Lean, the check goes where the [error](../reference/glossary.md#error) can happen, not at the end of the line. The Lean Enterprise Institute describes jidoka, one of the two pillars of the Toyota Production System, as giving machines and operators the ability to detect an abnormal condition and stop, which "enables operations to build in quality at each process". Shigeo Shingo called the same idea source inspection: control quality at the source of the error, rather than inspect finished products downstream. A poka-yoke works inside the process, at the station.

Your poka-yokes are checks of that kind when they run where the code is written, on each change, before the change reaches anyone who uses the code. With Lean's words, that picture stays in view. Mutation testing's words describe an analysis of a test suite; Lean's describe a device at its station, checked regularly, with a response ready for when it fails. That is why `pym` shows the [miss rate](../reference/glossary.md#miss-rate) in [zones](../reference/glossary.md#zone), as a gauge shows its reading, and why it pulls the andon cord, by exiting with status 1, when the miss rate is over the value you set as `andon`. In Lean, a pull of the cord is "a call for help with a built-in response time" (Mark Graban, Lean Blog), and the people who land commits answer it. [About the zones and the andon cord](zones-and-the-andon-cord.md) is about choosing those values and answering the pull.

## Where a miss points

Behind the word "poka-yoke" is a stance. The device was first called *baka-yoke*, "fool-proofing", until a worker at whose station one was installed took it to mean that management thought her a fool. Shingo renamed it after *poka*, the careless slip that anyone can make. In Smalley's words, "The new name puts the cause in the process, not in the person."

The same stance is in Poka-Yoke Mutation's words. A red rabbit comes from a simulated error that anyone could make, a person or an agent; [About verifying poka-yokes with red rabbits](why-red-rabbits.md) follows the chain from error to defect to [failure](../reference/glossary.md#failure). A miss means that your poka-yokes let a defect through, not that someone wrote bad code, and in the [countermeasure](../reference/glossary.md#countermeasure) for it, you change the poka-yokes or the code, not a person.

## Whose point of view the words take

The statuses are written from the poka-yoke's point of view, as an inspector's verdicts are: a poka-yoke [rejects](../reference/glossary.md#rejected) a red rabbit, or [falsely accepts](../reference/glossary.md#falselyaccepted) it. Mutation testing's words are written from the changed code's point of view: a mutant is killed, or it survives.

The number is counted from the same point of view. The miss rate is the share of red rabbits that your poka-yokes missed, so it falls as they get better, as a defect rate falls as a process gets better. A mutation score is the other share: 100 minus the miss rate.

## One language, with the meanings kept

Eric Evans calls a common, rigorous language between the people who build software and the people who know its domain, used in their conversations and in the code alike, the ubiquitous language ([Martin Fowler](https://martinfowler.com/bliki/UbiquitousLanguage.html) summarizes it). Poka-Yoke Mutation's domain is error-proofing, so its ubiquitous language is that of Lean and quality practice, and it is the same wherever you meet `pym`: in the command, `pym verify`; in the options, such as `zone.yellow`, `andon`, and `permit`; in the statuses, such as `FalselyAccepted`; in what `pym` prints; and in these pages.

Each term taken from Lean or quality practice has its public source in its entry in the Glossary. Where Lean and quality practice have no word, the term is mutation testing's: [`Pending`](../reference/glossary.md#pending), [`Timeout`](../reference/glossary.md#timeout), [`Ignored`](../reference/glossary.md#ignored), [`CompileError`](../reference/glossary.md#compileerror), [`RuntimeError`](../reference/glossary.md#runtimeerror), and test runner.

The words change and the meanings stay. Each term means what its counterpart in mutation testing means, the counts are the same, and each miss rate is 100 minus its counterpart's score, so a reader who knows mutation testing can translate term by term. In the [JSON log](../reference/reporters-and-logs.md), `pym` writes the words of the schema that mutation-testing tools share, because those tools read it.

## What the words cost

A reader who knows mutation testing has new words to learn for things they already know, and a reader who knows neither field learns words from a factory floor. The Glossary defines each word for a reader who knows neither, and the translation page has each term's counterpart for a reader who knows mutation testing.

Two other vocabularies would also fit. Mutation testing's words describe the same arithmetic from the changed code's point of view, with a score that rises as the poka-yokes improve, but with them, the factory practice behind the work, and its response to a failure, drops out of sight. Plain English, such as "test" and "a broken copy of the code", asks nothing new of a reader, but "test" alone doesn't say what the check is for, and plain words with no source drift as each writer picks a new one. Poka-Yoke Mutation uses the domain's words, each with a source, each defined once, and each linked to its definition where a page first uses it.
