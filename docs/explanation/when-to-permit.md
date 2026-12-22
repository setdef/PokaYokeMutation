# About deviation permits

![Pym, the red rabbit, ties a blank tag with a green ribbon to a red gear on a conveyor belt, before a gate with its bar raised and an hourglass on top. A row of brass gears without tags waits behind.](../images/tagged-part.webp)

When is accepting a [red rabbit](../reference/glossary.md#red-rabbit) the right answer to a [miss](../reference/glossary.md#miss), and why does `pym` still make that red rabbit and list it as [`Ignored`](../reference/glossary.md#ignored)? This page is about the judgment behind a [deviation permit](../reference/glossary.md#deviation-permit) and what a permit costs over time. [Deviation permit comments](../reference/deviation-permit-comments.md) has the grammar of `# pym permit`, and [How to grant a deviation permit for red rabbits](../how-to/grant-a-permit.md) has the steps.

## A permission given before the parts are made

The term comes from quality management. ISO 9000:2015 defines a deviation permit as "permission to depart from the originally specified requirements of a product or service prior to its realization", and adds that it "is generally given for a limited quantity of products and services or period of time, and for a specific use" ([ISO/TC 176, Terms in TC 176 standards](https://committee.iso.org/files/live/sites/tc176/files/Terms%20in%20TC%20176%20Standards%20Alphabetical%20Listing%20V1%202022%2009%2029.pdf)). The same standard defines a term for after the fact: a concession is permission to use or release a product that doesn't conform. A deviation permit comes first. Someone decides, before the parts exist, that some of them may depart from a requirement, how many, for how long, and why.

In [error-proofing verification](../reference/glossary.md#error-proofing-verification), the requirement is that every red rabbit runs through your [poka-yokes](../reference/glossary.md#poka-yoke). With a permit, you depart from it, and you write the permit in your code before `pym` makes the red rabbits of the next [verification](../reference/glossary.md#verification). Each part of the ISO picture has its counterpart:

- **A limited quantity.** A `# pym permit next-line` comment covers the red rabbits of one line.
- **A period.** A `# pym permit` comment without `next-line` covers the rest of the file, or the stretch of it up to a `# pym end permit` comment that lists the same [language construct](../reference/glossary.md#language-construct), or `all`.
- **A specific use.** The reason you write after the colon says why this departure is acceptable here. `pym` gives every red rabbit the permit covers that reason as its status reason, or `Ignored under a deviation permit comment that doesn't have a reason.` when you write none.

The [`permit`](../reference/pym-config-kdl.md#permit) option is the widest permit: it covers every red rabbit of a language construct, in every file of the [scope](../reference/glossary.md#scope), for every verification while it is set. You can't give it a reason: `pym` gives each such red rabbit the status reason `Ignored under a deviation permit: the permit option lists "StringLiteral".` for `StringLiteral`. Measured against ISO's limits, it is the least limited permit `pym` reads.

## When a permit is the right answer

A miss calls for a [countermeasure](../reference/glossary.md#countermeasure): implement a poka-yoke, strengthen one, or remove the code. Each changes something, so that in the next verification your poka-yokes reject the red rabbit or the red rabbit is gone. Granting a permit changes neither your poka-yokes nor your code. The permit is the record of a decision that this defect, in this place, isn't one your poka-yokes need to detect.

From your side, every red rabbit has a [defect](../reference/glossary.md#defect): a change that a person or an agent could make by mistake. The question behind a permit is whether that defect matters enough to guard against. A permit is the right answer when the reply is no:

- **Nobody relies on what the defect breaks.** The wording of a message that your code writes to its logger, which people read and no program parses, is the usual case. A poka-yoke that pinned the wording would fail on every rewording, and a team that keeps such a poka-yoke learns to edit it without thinking, which makes it a poor device.
- **Guarding against it costs more than the defect risks.** Some code is hard for a poka-yoke to reach: a branch that runs only when the disk is full, or a fallback for a service that never fails while your poka-yokes run. Whether the risk is worth the cost is a decision about risk. Make it with whoever on your team decides how much risk to accept, and write the decision as the reason.
- **A countermeasure is planned, and the permit lasts until it lands.** This is the "period of time" in ISO's sense. Say so in the reason, and end the permit when the countermeasure lands.

A permit is the wrong answer when the true reply is "nobody has written that poka-yoke yet". A red rabbit with [no controls](../reference/glossary.md#nocontrols) is the plainest case: no poka-yoke ran its code, so you have no evidence that the defect is harmless. A permit is also the wrong answer when you grant it to bring the miss rate under [`andon`](../reference/pym-config-kdl.md#andon). [How to choose a countermeasure for a miss](../how-to/answer-a-miss.md) has the steps for reading a miss and choosing among the countermeasures.

## A permit covers only the language constructs it lists

A permit covers the red rabbits of the language constructs it lists, and no others. Here is a logged message in the `total` method of Acme's shop's `Invoice`, with a permit for its `StringLiteral` red rabbits:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
class Invoice
  # The rest of Invoice, its logger among it, is left out here.

  # The amount due: the subtotal less the discount.
  def total
    # pym permit next-line StringLiteral: the message is for people, and no program parses it
    logger.info("Applying the discount")
    subtotal - discount
  end
end
```
<!-- SPDX-SnippetEnd -->

`pym` gives the `StringLiteral` red rabbits of the `logger.info` line the status `Ignored`, with the reason after the colon. Red rabbits of other language constructs on that line, and every red rabbit on the lines after it, run through your poka-yokes as before.

A permit can also mean one more red rabbit in the verification. A red rabbit whose language construct is `CallExpression` has a call that stands as a statement replaced with `nil`, and `pym` makes one only where every other red rabbit inside that call is under a permit, or where there is none. While the string's red rabbits run through your poka-yokes, `pym` doesn't make a `CallExpression` red rabbit for that call. Once the permit covers them, `pym` makes one with the `logger.info` call replaced with `nil`. After a permit for the wording, the question that remains is whether anything notices that the message is never logged.

## Why `pym` still makes the red rabbit

`pym` makes each red rabbit that a permit covers, gives it the status `Ignored` with the permit's reason, and lists it in the [error-proofing verification log](../reference/glossary.md#error-proofing-verification-log). It doesn't build that red rabbit into your code, and doesn't run it through your poka-yokes.

`pym` could leave such a red rabbit out of the verification altogether. It doesn't, because **Poka-Yoke Mutation**'s rule is to tell the truth. A red rabbit under a permit is neither [detected](../reference/glossary.md#detected) nor missed. `pym` doesn't know whether your poka-yokes would reject it, so the red rabbit counts toward neither [miss rate](../reference/glossary.md#miss-rate), and the JSON and HTML logs say why. A red rabbit left out would look the same as code where no error was ever simulated, and nobody reading the log could tell a decision from a gap. Listed, each red rabbit under a permit has its place in your code, its language construct, and the reason someone gave. That record is what lets a team review its permits.

`pym` also gives the status `Ignored` to red rabbits that it can't build into your code, each with a reason that says so. [Statuses, counts, and miss rates](../reference/statuses-counts-and-miss-rates.md) has every way a red rabbit gets the status, and [Reporters and their logs](../reference/reporters-and-logs.md) has where each log shows it.

## What a permit costs over time

A permit is cheap to write and easy to forget. Its cost grows when it outlives its reason.

`pym` leaves every red rabbit under a permit out of the miss rate. Permit a red rabbit that your poka-yokes would [falsely accept](../reference/glossary.md#falselyaccepted), and the miss rate falls, though no poka-yoke changed. That is right while the reason holds, because the defect doesn't matter. Once the reason no longer holds, the miss rate that `pym` shows in a [zone](../reference/glossary.md#zone) leaves out a real miss, and where that miss would have put the miss rate over `andon`, `pym` doesn't pull the andon cord. [About the zones and the andon cord](zones-and-the-andon-cord.md) explains both.

A permit also covers code that didn't exist when someone wrote it:

- A `# pym permit` comment with no `# pym end permit` covers every line that anyone adds below it later, in that file.
- The `permit` option covers every file of the scope, the files added after it was set among them.
- A `next-line` comment covers whichever line holds code after it. Insert a line between the comment and the line it was written for, and `pym` applies the permit to the inserted line instead.

The reason stays as written while the code around it changes. A reason that says "no program parses it" stays true only while no program reads that message.

Keeping a permit to a limited quantity and time, as ISO describes, keeps that cost down. A permit limited to one line costs less than one for a stretch of a file, a stretch that ends at `# pym end permit` costs less than one that runs to the end, and a comment costs less than the option. With a reason that says what would make it false, such as "until the poka-yokes can stand in for the billing service", whoever reads it next knows when to end the permit. The JSON and HTML logs of each verification list every red rabbit under a permit with its reason, so a team can read the list whenever it reviews its misses.
