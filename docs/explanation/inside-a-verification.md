# About the steps of a verification

![Pym, the red rabbit, heaves the lever of a railway switch where the track divides, one way marked by a ruby on a post and the other by a shield.](../images/railway-switch.webp)

**Poka-Yoke Mutation** could verify your poka-yokes by the shortest path: change your code, run every poka-yoke, put the code back, and repeat. `pym` takes a longer one. It runs a [green rabbit test](../reference/glossary.md#green-rabbit-test) first. It builds every [red rabbit](../reference/glossary.md#red-rabbit) into your code once, each behind a switch, and turns them on one at a time. It runs each red rabbit only through its [controls](../reference/glossary.md#controls), in a process of its own, with a time limit. Each of those steps in a [verification](../reference/glossary.md#verification) has a reason, and each has a cost.

The reasons come back to one rule: a red rabbit counts as [rejected](../reference/glossary.md#rejected) only when your [poka-yokes](../reference/glossary.md#poka-yoke) really ran with it in your code and one of them failed. When `pym` can't tell, it says so. Speed matters too, because `pym` runs your poka-yokes hundreds or thousands of times in one verification, but an answer that comes quickly and isn't true is no use to you.

## Why the green rabbit test comes first

In a factory, whoever verifies an error-proofing device runs a known-good master part, a green rabbit, through it, as well as known-defective red rabbits. A machine that rejects a good part can't show whether it rejects a bad one: you learn nothing when it rejects the bad one too.

Your poka-yokes are in the same position. A poka-yoke that fails on your unchanged code can fail with every red rabbit in your code too, whatever the red rabbit's [defect](../reference/glossary.md#defect), and each of those red rabbits would look rejected while the poka-yoke detected nothing. So `pym` runs your unchanged code through your poka-yokes first, and a poka-yoke that fails there is a [false alarm](../reference/glossary.md#false-alarm): `pym` ends the verification with exit status 2 rather than report rejections that might not be real. [How to fix a verification that ends with status 2](../how-to/fix-a-verification-that-cant-finish.md) covers what to do then.

From the green rabbit test, `pym` also learns what it needs for every later step: which poka-yokes you have, how long each takes, and which parts of your code each one runs. The last of these is how each red rabbit gets its controls.

## Why every red rabbit is built in once, behind a switch

`pym` can make hundreds or thousands of red rabbits from one file. Writing each one into the file separately, and loading your project again for each, would cost a load of your project per red rabbit before any poka-yoke ran.

Instead, `pym` builds every red rabbit into your code once, each behind a switch, and turns them on one at a time. Each switch checks which red rabbit is on, and runs your original code or that red rabbit's change. With no red rabbit on, the code does what yours does, line for line.

`pym` leaves your files as they are. It keeps the code with the switches in a temporary folder, and when Ruby loads one of your files, `pym` hands Ruby that code under the file's own path. Every line stays on the line where it was, so `__FILE__`, `__dir__`, backtraces, and the line numbers in a failure message are your project's. A copy of your project in another folder would change all of these, and a poka-yoke that checks a path or a backtrace could fail for a reason that has nothing to do with the red rabbit.

The switches do a second job in the green rabbit test. Each switch that your poka-yokes reach tells `pym` which red rabbits it holds, and `pym` records them against the poka-yoke that is running. That record is exact: it shows each red rabbit's change and the poka-yokes that ran it, even where several red rabbits share one line.

A file that your project loaded before `pym` could build red rabbits into it has no switches in it. `pym` can't turn its red rabbits on, so it lists them as [`Ignored`](../reference/glossary.md#ignored), with the reason, rather than report a result for code that never changed.

## Why a red rabbit runs only through its controls

A poka-yoke that never runs the code a red rabbit changes can't reject that red rabbit, whatever the change is. Running it would cost its whole time and could only end with the red rabbit accepted. So `pym` runs each red rabbit through its controls alone: the poka-yokes that, in the green rabbit test, accepted your unchanged code and ran the part of it that the red rabbit changes. A red rabbit in code that three of your four hundred poka-yokes run takes the time of those three. [How to make a verification take less time](../how-to/speed-up-a-verification.md) shows how to read where the time goes in yours.

What happens to code that no poka-yoke runs follows from this. A red rabbit with [no controls](../reference/glossary.md#nocontrols) has nothing to run through, so `pym` doesn't run it at all. It is still a [miss](../reference/glossary.md#miss): a defect there would reach your users with no poka-yoke in its way. [About verifying poka-yokes with red rabbits](why-red-rabbits.md) explains why the [miss rate](../reference/glossary.md#miss-rate) counts it.

## Why a static red rabbit runs through every poka-yoke

Some code runs once, when its file loads, rather than while a poka-yoke runs: a constant's value, a class body, a method defined from a list. A red rabbit there is a [static red rabbit](../reference/glossary.md#static-red-rabbit).

Its change takes effect while the file loads, and what the change set, such as a constant's value, stays for every poka-yoke that runs afterward. The record from the green rabbit test can't show which poka-yokes will read that value, because they read it long after the switch was reached. So `pym` runs a static red rabbit through every poka-yoke that accepted your unchanged code in the green rabbit test. That costs more time per red rabbit, and every poka-yoke that could reject the red rabbit runs.

A static red rabbit also has to be on before your code loads, or its change never happens. So `pym` starts its process fresh, with the red rabbit already on, on every system.

## Why each red rabbit runs in a process of its own

A poka-yoke can leave something behind: a changed global, a constant's new contents, an environment variable, a class it defined. If the next red rabbit ran in the same process, its result could depend on what ran before it, and a red rabbit could look rejected only because an earlier poka-yoke left the process in a state where everything fails. A long-lived process that switches from one red rabbit to the next would be faster, because it loads your project once, and it would carry what each poka-yoke left behind into the next red rabbit.

So each red rabbit runs through its controls in a process of its own, which starts from the same state as every other. Where Ruby has `fork`, on Linux and macOS, `pym` loads your project and your poka-yokes once, then forks one process per red rabbit from that loaded process. The forked process turns its red rabbit on and runs its controls.

Ruby on Windows can't fork. There, each red rabbit gets a process started fresh, which has to load your project and your poka-yokes again, at the cost of your project's load time for every red rabbit. `pym` starts those processes ahead, so that one loads while others run, which hides part of that cost while processors are free. A verification on Windows still takes longer than the same verification on Linux or macOS. [The processes that run your poka-yokes](../reference/processes.md) has what each process holds and how `concurrency` counts them.

## Why a red rabbit has a time limit, and why a timeout counts as detected

Some defects make code run forever: a loop whose end condition can never be met, or a recursion that never stops. Without a time limit, the process of one such red rabbit would run forever, and the verification would never end.

`pym` sets the limit from the green rabbit test: the time your unchanged code took in that red rabbit's controls, multiplied by a factor, plus a fixed margin and the time the green rabbit test spent outside your poka-yokes. So each red rabbit gets more time than its controls needed with no defect in your code. The configuration reference holds the formula, under [`timeout-ms`](../reference/pym-config-kdl.md#timeout-ms).

`pym` runs the green rabbit test with no other poka-yokes running beside it, and processes that run at once slow each other, so a red rabbit can run past a limit that it would have met alone. `pym` runs each red rabbit that ran past its limit again. First it measures how much the processes that run at once slow your poka-yokes on your unchanged code, and widens those red rabbits' limits by that much. Where it can't measure the slowdown, it runs each of those red rabbits alone.

A red rabbit that still runs past its limit, with no poka-yoke failing first, gets the status [`Timeout`](../reference/glossary.md#timeout), and it counts as [detected](../reference/glossary.md#detected). With that defect in your code, your poka-yokes would never finish in CI, and the build would show it. The defect wouldn't reach your users unseen, which is what a poka-yoke is for. If `pym` counted it as a miss, it would ask you for a [countermeasure](../reference/glossary.md#countermeasure) against a defect your poka-yokes already stop.

A limit can also be too short: on a slow or busy machine, a red rabbit whose poka-yokes would have finished can run past it. [How to set the time limits](../how-to/set-time-limits.md) covers choosing values for such a machine.

`pym` takes each of these steps within one verification. [About reusing stored results](stored-results.md) explains when `pym` can skip running a red rabbit through your poka-yokes again in a later verification.
