# How to set the time limits for red rabbits and the green rabbit test

![Pym, the red rabbit, turns a winding key on the frame of an hourglass while its sand runs down.](../images/hourglass-key.webp)

This guide starts from one of two problems on a machine slower or busier than yours, such as a CI runner. In the first, `pym verify` ends with [exit status 2](../reference/pym-command.md#exit-statuses-of-pym-verify) because the [green rabbit test](../reference/glossary.md#green-rabbit-test) took longer than its time limit. In the second, the log lists [red rabbits](../reference/glossary.md#red-rabbit) with [`Timeout`](../reference/glossary.md#timeout) that you suspect come from the machine and not from a [defect](../reference/glossary.md#defect). The guide ends with [`green-rabbit-test-timeout-minutes`](../reference/pym-config-kdl.md#green-rabbit-test-timeout-minutes), [`timeout-factor`](../reference/pym-config-kdl.md#timeout-factor), or [`timeout-ms`](../reference/pym-config-kdl.md#timeout-ms) set for that machine.

## Know what each limit is measured against

`pym` has two kinds of time limit, and they differ on a slow machine.

- **The green rabbit test's limit** is a fixed number of minutes, `green-rabbit-test-timeout-minutes`, 5 unless you set it. It is the same on every machine, so on a slower machine, your poka-yokes come closer to it.
- **Each red rabbit's limit** comes from the green rabbit test on the same machine: the time that the red rabbit's [controls](../reference/glossary.md#controls) took there, times `timeout-factor` (1.5 unless you set it), plus `timeout-ms` (5000 unless you set it), plus the time that the green rabbit test took outside your [poka-yokes](../reference/glossary.md#poka-yoke). On a machine that is slow all through the [verification](../reference/glossary.md#verification), `pym` gives every red rabbit a longer limit without any change from you.

After the green rabbit test, before it runs any red rabbit through your poka-yokes, `pym` prints the green rabbit test's times, unless you set [`log-level`](../reference/pym-config-kdl.md#log-level) above `info`. For Acme's shop, whose times differ a little from run to run:

```text
In the green rabbit test, 7 poka-yokes accepted your unchanged code in 0 seconds: 3 ms inside the poka-yokes and 2 ms outside them, which pym adds to each red rabbit's time limit.
```

To read these times alone, run `pym verify --green-rabbit-test-only`. With [`green-rabbit-test-only`](../reference/pym-config-kdl.md#green-rabbit-test-only), `pym` ends the verification after the green rabbit test.

Before you change a red rabbit's limit, weigh what each mistake costs. A red rabbit with `Timeout` counts as [detected](../reference/glossary.md#detected). With a limit that is too short, a red rabbit that your poka-yokes would have falsely accepted gets `Timeout` instead, so the log lists it as detected and the [miss rate](../reference/glossary.md#miss-rate) comes out lower than it is. With a limit that is too long, `pym` waits longer for the poka-yokes that never finish, and the verification takes that much longer. When you are unsure, raise the limit.

## If the green rabbit test takes longer than its limit

`pym` stops the verification with exit status 2 and prints a message such as this one, from a run with the limit set to 0:

```text
Your poka-yokes took more than 0.0 minutes in the green rabbit test, the limit in green-rabbit-test-timeout-minutes. If your poka-yokes need longer than that to run once, raise the limit, in the configuration file or with --green-rabbit-test-timeout-minutes.
```

1. On the machine where the limit ran out, time one run of every poka-yoke with your test runner, as `bundle exec rake test` runs them for Acme's shop.
2. Set `green-rabbit-test-timeout-minutes` above that time, with room for that machine's slowest run. For poka-yokes that take 6 minutes once on a CI runner:

   ```kdl
   green-rabbit-test-timeout-minutes 15
   ```

3. Run `pym verify --green-rabbit-test-only` on that machine. `pym` ends after the green rabbit test, and ends with exit status 2 again only if the limit is still too short or the test fails for another reason.

The value is in minutes, and may have a fraction: `0.5` is 30 seconds. If the green rabbit test ends with status 2 for another reason, such as a [false alarm](../reference/glossary.md#false-alarm), [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md) covers each cause.

## If red rabbits get `Timeout` on a slow machine

First decide whether the machine is the cause. A defect can make your code run without end, such as a changed condition that ends a loop. Your poka-yokes detect that defect by running past the limit, and with a longer limit, the verification only takes longer. Suspect the machine when you see any of these:

- The count in the log's `# Timeout` column changes from one verification to the next on the same commit.
- The red rabbits with `Timeout` have changes that can't make your code run longer, such as a changed string in a message.
- The same red rabbits are rejected or falsely accepted when you verify the same commit on a faster machine.

A red rabbit's `Timeout` already comes from a second try: `pym` runs each red rabbit whose poka-yokes ran past its limit through them again, with the limit widened for the processes that run at once, as [`Timeout`](../reference/statuses-counts-and-miss-rates.md#timeout) describes.

Then raise the option that fits the kind of slowness:

- **If the machine's speed changes during the verification,** as a CI runner's does when other jobs share its processors, raise `timeout-factor`. `pym` multiplies it by the time that each red rabbit's controls took in the green rabbit test, so the red rabbits whose controls took longer get more room:

  ```kdl
  timeout-factor 3
  ```

- **If red rabbits whose controls take a few milliseconds get `Timeout`,** the time goes to pauses of a fixed length, such as a process starting or a busy disk, and a factor times a few milliseconds is still a few milliseconds. Raise `timeout-ms`, which `pym` adds to every red rabbit's limit:

  ```kdl
  timeout-ms 10000
  ```

Verify the same commit again on that machine, and compare the `# Timeout` column. Raise the option again if the count still changes from one verification to the next.

## Set the limits for one machine alone

The defaults may suit your own machine. To keep them there and give a CI runner longer limits, set the limits where only the CI job reads them.

On the command line, `pym` uses a flag's value in place of the option's value in the configuration file, as [`pym verify`](../reference/pym-command.md#pym-verify) describes:

```sh
pym verify --timeout-factor 3 --green-rabbit-test-timeout-minutes 15
```

Or keep a second configuration file for CI, and name it with [`--config-file`](../reference/pym-command.md#pym-verify---config-file). For Acme's shop, `.config/pym/ci.kdl` has the shop's options and the CI runner's limits:

```kdl
test-runner minitest
reporters clear-text progress html
timeout-factor 3
timeout-ms 10000
green-rabbit-test-timeout-minutes 15
```

```sh
pym verify --config-file .config/pym/ci.kdl
```

`pym` reads only the file that you name, so the second file has every option that the CI job needs, not only the limits. [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md) has the rest of the CI job.
