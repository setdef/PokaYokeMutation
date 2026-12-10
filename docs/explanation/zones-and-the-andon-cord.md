# About the zones and the andon cord

![Pym, the red rabbit, looks through a telescope at a lighthouse whose beam fans out in green, yellow, and red, while a rope strung along posts leads to a brass bell.](../images/lighthouse-and-bell.webp)

A [verification](../reference/glossary.md#verification) of your [poka-yokes](../reference/glossary.md#poka-yoke) can end with its miss rate in the red zone and `pym` exiting with status 0, so that your CI build passes. That is by design. `pym` shows every miss rate in a [zone](../reference/glossary.md#zone), and pulls the [andon](../reference/glossary.md#andon) cord only when the whole verification's [miss rate](../reference/glossary.md#miss-rate) is over [`andon`](../reference/pym-config-kdl.md), a value that you set and that has no default. This page is about why **Poka-Yoke Mutation** has zones and a cord that do different jobs, what a pull of the cord asks of your team, and how to think about the values you choose.

The exact comparisons, such as what happens when a miss rate equals `zone.yellow` or `andon`, are in [Statuses, counts, and miss rates](../reference/statuses-counts-and-miss-rates.md). The values each option takes are in [the configuration file](../reference/pym-config-kdl.md).

## A gauge and a cord

Both ideas come from the factory floor, where they are two different devices.

On a factory gauge, the green, yellow, and red zones are painted on the dial, "so that a reading outside normal range is visible without knowing the specific setpoint" ([Art of Lean](https://artoflean.com/reference/visual-management/)). Anyone who walks past can see where the needle stands. The gauge doesn't call anyone, and the machine keeps running.

`pym` shows a miss rate the same way. In the clear-text log, the line under the table has the whole verification's miss rate and its zone, and in the table `pym` colors the miss rate of each file, of each folder, and of all files, and each [miss rate based on controlled red rabbits](../reference/glossary.md#miss-rate-based-on-controlled-red-rabbits), by its zone. You set where the zones start with [`zone.yellow`](../reference/pym-config-kdl.md) and [`zone.red`](../reference/pym-config-kdl.md). `pym` uses a zone only to show a miss rate: whatever zone a miss rate is in, `pym` exits the same way.

The andon cord is another device. An operator who sees a problem pulls it to call for help, and a light shows the team leader where to go. A pull is a request, and in Toyota's design it doesn't stop the line at once: the line runs on to the next fixed position, and if the team leader and the operator solve the problem before then, the line never stops ([Lean Blog](https://www.leanblog.org/2026/06/andon-cord-stop-the-line-myth/); [Gemba Academy](https://blog.gembaacademy.com/2008/03/12/fixed_position_stop_system/)).

`pym` runs at one station of your work: a verification. So all it can do with the cord is signal. When the whole verification's miss rate is over `andon`, `pym` prints a line that says it pulled the andon cord, with the miss rate and the value of `andon`, and exits with [status 1](../reference/pym-command.md). Whether anything stops is up to the people, agents, and programs that land your commits.

Kept apart, each does one job. A verification has many readings, two for each file, for each folder, and for all files, and a gauge can show all of them at once. A call for help has to be about one thing that someone can answer, so `pym` pulls the cord for one reading alone: the whole verification's miss rate. In that miss rate, the [red rabbits](../reference/glossary.md#red-rabbit) with [no controls](../reference/glossary.md#nocontrols), in code that no poka-yoke runs, count as misses; [About verifying poka-yokes with red rabbits](why-red-rabbits.md) says why.

## What answers a pull

In a factory, the cord works only because someone comes when it is pulled. The Lean Blog's account of *The Toyota Way Fieldbook* puts it plainly: the cord is "a call for help with a built-in response time", and that response time "only works if there's a team leader close enough, and free enough, to come running" ([Lean Blog](https://www.leanblog.org/2026/06/andon-cord-stop-the-line-myth/)).

Only the program that runs `pym` sees exit status 1. Most often that is a CI job that [fails the build on status 1](../how-to/fail-the-ci-build.md). What happens next depends on how your team lands commits, and the two common answers differ.

**A reviewer, before the change merges.** Where commits land through pull requests, a change whose build failed waits at the review, before it reaches the trunk. Whoever reviews it, a person or an agent, sees that `pym` pulled the cord and decides: write a [countermeasure](../reference/glossary.md#countermeasure) for each [miss](../reference/glossary.md#miss), grant a [deviation permit](../reference/glossary.md#deviation-permit), or accept the risk and merge anyway. This is close to the fixed-position stop: the change goes on toward the trunk only once someone has answered the call, and the answer is a judgment about this change.

**An automated build cop, after it lands.** Where commits go straight to the trunk, some teams let a program answer a broken build: the best implementations "perform automatic rollback of a broken commit that lands in the trunk", and the developer is notified ([Trunk Based Development](https://trunkbaseddevelopment.com/observed-habits/)). Such a program answers at once and never tires. But it can only undo: it can't choose a countermeasure, and it can't decide that a risk is worth accepting. Someone still has to answer the miss itself, and after a revert, that work goes back to whoever wrote the commit.

Neither answer is wrong. What matters is that each pull gets one. When nobody answers the cord, people learn that the signal means nothing, and Lean writers warn against exactly that: "Every visual indicator must be connected to a defined response: who responds, how fast, and what action they take" ([Art of Lean](https://artoflean.com/reference/visual-management/)).

## Choosing the values is a decision about risk

No miss rate is right for every project. In statistical quality control, where a control chart's limits go is "a purely arbitrary number", and the choice "would depend on the amount of risk the management of the quality control program is willing to take" ([NIST/SEMATECH](https://www.itl.nist.gov/div898/handbook/pmc/section3/pmc31.htm)). `zone.yellow`, `zone.red`, and `andon` are the same kind of choice. Whoever decides how much risk your team accepts decides them, and the configuration file is where everyone can read the decision.

Ask a few questions when you make it.

- **What would a miss cost?** In Acme's shop, if your poka-yokes [falsely accept](../reference/glossary.md#falselyaccepted) a red rabbit that changes `Invoice`'s discount, a real defect there could put a wrong total on a customer's invoice. A team whose code moves money, or saves people's data, has more reason for low values than a team whose code only affects an entertainment newsletter.
- **What will the team do in each zone?** If nobody acts on a zone, it is only paint. A team might agree that nobody acts on green, that in yellow the reviewer of each change reads the misses in its files, and that in red someone writes a countermeasure before the next release. Set the values where those answers make sense to you.
- **Where should the cord sit beside the zones?** With `andon` equal to `zone.red`, a pull and the whole verification's miss rate in the red zone mean the same thing, and the yellow zone shows that a pull is near. With `andon` above `zone.red`, the red zone becomes a warning, and the cord is kept for something worse.
- **Who will answer, and how often?** If `pym` rarely pulls the cord, the team may never learn to answer it. The Lean Blog tells of a Ford plant whose workers pulled the cord twice a week, while workers at a Toyota plant pulled it about 2,000 times a week, and "Nobody believes Ford had a thousand times fewer problems." Set `andon` so high that `pym` never pulls the cord, and a verification without a pull means little.

A team whose code already has many misses can start with `andon` just over today's miss rate, so that `pym` pulls the cord for a change that makes things worse, and lower it as countermeasures land. [Keep the miss rate down as the code changes](../tutorials/keep-the-miss-rate-down.md) is a lesson in that, over a series of commits.

## Why `andon` has no default

`zone.yellow` and `zone.red` have defaults, 20 and 40, because `pym` uses a zone only to show a reading. If a default doesn't fit your project, the cost is a color you read differently until you set your own.

`andon` is different. A pull can fail a build, and someone has to answer it. With a default, `pym` could pull the cord in the first verification after you install it, and your CI build would fail before anyone on the team had decided what miss rate to accept or who would answer the call. Liker and Meier are explicit that a plant should not implement stop-the-line until the structure that answers the cord exists ([Lean Blog](https://www.leanblog.org/2026/06/andon-cord-stop-the-line-myth/)). So `pym` never pulls the cord until you set `andon`: setting it is the moment your team says that a pull will be answered, and by whom.
