<!-- Agents must ask before editing this file, and every edit must be reviewed by a human before reaching trunk. -->

# The voice of Poka-Yoke Mutation

This guide is for anyone who writes the words of **Poka-Yoke Mutation**: the messages and logs that `pym` prints, and the pages of its documentation. It covers who acts in a sentence, which word a sentence needs, and how to write a negative. The [Glossary](../reference/glossary.md) defines every term, once; this guide doesn't repeat its definitions.

The vocabulary comes from Lean manufacturing. There, a poka-yoke is a device that prevents a mistake or detects the defect it leaves, and a red rabbit is a part made defective on purpose, to check that the device rejects it. `pym` does the same for code: your automated tests are the poka-yokes, and `pym` puts one known defect at a time into your code and runs it through them. A sentence in this voice holds true in both worlds, and most of this guide is about checking that it does.

## Whom a sentence is about

"The user" can mean several people: whoever configures `pym`, whoever writes the code and runs a verification, whoever answers when a build fails, or the people who use the software that `pym` verifies. On some teams one person is all of them; on others, each is someone different. A reader who meets "the user" has to guess which.

Before you write a page, think about who will read it, and what that reader does with `pym`. Write "you" for that reader. Where a sentence is about someone else, say who, in words that hold on any team: "whoever answers the failed build", not a job title. Remember that the one acting may be an agent, and write so the sentence holds for an agent as well as a person.

Lean has names for some of these roles, which help where a page leans on the Lean picture: the operator, who can make the error and who runs the red rabbit test; the team leader, who answers the andon; and management, which decides how much risk to accept. Use them to think with, and name them on a page only where the comparison helps the reader.

## Who acts

The actors in these pages are `pym`, the running program; your poka-yokes; and people. A verification, a red rabbit, a log, a result, a page, and a file are things that `pym` or a person makes, reads, or changes. They never observe, run, decide, want, or name anything. For each sentence, ask who does what its verb says, and make that one the subject.

```text
# Wrong: a verification doesn't observe, and a red rabbit doesn't run
Nothing that the verification observes has changed since, so no red rabbit runs.

# Right
None of the files, options, or Ruby that those results rest on has changed, so pym doesn't run those red rabbits through your poka-yokes again.
```

Write `pym`, in code font, for the running program, where it does something the reader sees or has to answer. Write **Poka-Yoke Mutation**, in bold on its first use in a page, for the product and the project. Once the name has appeared, you may write PYM for it if the short form reads better.

### What each actor can do

Ask what is literally true of the act, and choose the verb from the answer. Some acts are one actor's alone:

- **Only your poka-yokes reject a red rabbit, or falsely accept it.** `pym` makes red rabbits and runs them through the poka-yokes; it never judges your poka-yokes. Inspecting is the poka-yoke's act too.
- **A red rabbit runs through the poka-yokes,** as a defective part runs through a machine. "`pym` runs a red rabbit" without "through" reads as running the code, which isn't what happens.
- **`pym` simulates an error, and the result is a red rabbit with a real defect.** Ask which the sentence is about. Where it's about the act and why the defect is there, `pym` simulates errors. Where it's about the red rabbit itself, `pym` makes it; Lean writing has no term for making one. A red rabbit never simulates anything: its defect is real.
- **`pym` pulls the andon cord; people decide whether the line stops.** `pym` runs at one station, so all it can do is signal, by exiting with a non-zero status. A pull of the cord is a request, and the people who land commits answer it.
- **`pym` verifies your poka-yokes, never your code or one red rabbit.** A poka-yoke that fails shows a defect in your code; the miss rate shows how well your poka-yokes detect defects.

```text
# Wrong: pym doesn't reject red rabbits
pym rejected 29 of the 43 red rabbits.

# Right
Your poka-yokes rejected 29 of the 43 red rabbits.

# Wrong: pym can't stop the line
Line stopped.

# Right
Andon cord pulled: the miss rate is over 50%.
```

The Glossary defines [error](../reference/glossary.md#error), [defect](../reference/glossary.md#defect), and [failure](../reference/glossary.md#failure) as three links of one chain. When a sentence uses one of them, check that it means that link and not another: the mistake, the flaw it leaves in the code, or the event when the code goes wrong.

## Which word

Use the words of the domains this project draws on: Lean and quality writing for error-proofing, Stryker Mutator's words where Lean has none, and Ruby's for the code. Don't coin a term, and don't give a domain's word a sense its sources don't. Before you use a term that the Glossary doesn't define, find a public source that uses it in that sense. If none does, say what you mean in plain words.

The Glossary has the terms the maintainer has settled, each with its source. Choose each one from what is true in the sentence, never by swapping it in for an older word: swapping one word in leaves the sentence around it saying something else. Some choices take more thought than a definition:

- **"Poka-yoke" or "test".** Each of your automated tests is a poka-yoke, in every role: as it rejects a red rabbit, as what your test runner runs, and as what a countermeasure implements or strengthens. "Test" stays in the names of tools and files, as their makers spell them, with a qualifier for the kind of test meant, and in the domain's "red rabbit test" and "green rabbit test"; never bare. More than one are poka-yokes.
- **A red rabbit and its language construct.** A red rabbit is your whole code with one defect, so it isn't *in* a language construct; its simulated error lands in one. Join them with a possessive ("a red rabbit whose language construct is `StringLiteral`"), and when you mean the construct's name, as in a permit's list, say "name".
- **"Verification", not "run", for one error-proofing verification.** "Run" stays a verb.
- **Zones and the andon cord, not andon lights.** A miss rate's green, yellow, and red are a gauge's zones: they show where a reading stands, as the zones painted on a gauge do, and they aren't andon lights. In these pages the andon appears only as its cord, which `pym` pulls by exiting with a non-zero status. So `pym` never lights an andon or turns one red, and "cord" always comes with "pull".

```text
# Wrong: "test" for the device, in a countermeasure
Countermeasure: write a test that runs line 31.

# Right
Countermeasure: implement a poka-yoke that runs line 31.

# Wrong: a red rabbit isn't in a construct
A permit covers every red rabbit in the language constructs it lists.

# Right
A permit covers every red rabbit whose language construct it lists.

# Wrong: the colors are a gauge's zones, not andon lights
The andon turned red: miss rate 52.5%.

# Right
Miss rate 52.5%, in the red zone.
```

### Stryker Mutator's words

In pages and output for people who use `pym`, name and compare Stryker Mutator only on [Poka-Yoke Mutation for those coming from Stryker Mutator](../reference/coming-from-stryker-mutator.md). Elsewhere, name only what belongs to Stryker Mutator: the Stryker Dashboard, `STRYKER_DASHBOARD_API_KEY`, the editor extension that `pym serve` serves, and the JSON log's schema, whose fields and values keep Stryker's words. "Mutation score" is a Stryker term, for things such as the Stryker Dashboard's `mutationScore`; where you use it, say that it is 100 minus the miss rate. Where a page needs the idea behind mutant schemata, explain it in plain words; the term stays in contributor documentation.

```text
# Wrong: a mutation-testing term in Poka-Yoke Mutation's voice
6 mutants survived.

# Right
6 red rabbits falsely accepted.
```

## Statuses and numbers

A status is code where it is a value, as in a list of statuses: `FalselyAccepted`, `NoControls`. In a sentence, write it in lowercase with its noun: "a red rabbit falsely accepted". A miss rate is lower when the poka-yokes are better; never write a number about the poka-yokes that rises as they improve.

## Negatives

Don't write a verb of doing with "no", "none", or "nothing": "`pym` makes no red rabbit", "the loop prints nothing". The reader can't tell which negation you mean. Ask first what the reader needs. Where the reader needs to know what happens, write the positive. Where the reader expects something that doesn't happen, write the negative, and find out at the source which negative is true: whether it doesn't happen, can't, never does, won't, mustn't, needn't, or something else. Each says something different.

```text
# Wrong
pym simulates no error in an ERB template.

# Right: the reader needs to know what happens
pym skips ERB templates.

# Right: the reader expects red rabbits from every file
pym doesn't make red rabbits from ERB templates.
```

"Has no" and "with no" state a plain lack: "a red rabbit with no controls". Where "has no" hides a rule, write the rule: "Don't write a reason for `# pym end permit`."

## Other rules

- **"Own".** Write "own" only where the reader can see what it contrasts with, and the contrast is true.
- **Proof.** In a page for people who use `pym`, don't tell what the project has checked so far or where a figure came from. Keep the fact the reader can act on.
- **The writer's vocabulary.** Words for how documentation is written, such as "edge case", "boundary behavior", "happy path", or "the reader", are for the person writing a page, not for the page. Write the case itself: "a miss rate equal to the value", not "an edge". To send the reader to where the cases are, write "See [the section] for details."
- **Links.** In a page for people who use `pym`, link the first use of each term that the Glossary defines to its heading there.

## How the output sounds

These lines show the voice, not a format to copy: the strings `pym` prints are decided with the code. A log's summary, with counts that add up:

```text
Simulated 43 errors in app/models/invoice.rb.
Detected 31 of 40: 29 red rabbits rejected, 2 with Timeout.
Missed 9 of 40: 6 red rabbits falsely accepted, 3 with no controls.
Not counted: 2 red rabbits ignored under a deviation permit, 1 with RuntimeError.
Miss rate 22.5%, in the yellow zone.
```

One miss, and the countermeasure it calls for:

```text
Red rabbit falsely accepted: == changed to != (EqualityOperator) at app/models/invoice.rb:14.
Controls: test/models/invoice_test.rb:22.
Countermeasure: strengthen a poka-yoke that runs line 14, or remove the code.
```
