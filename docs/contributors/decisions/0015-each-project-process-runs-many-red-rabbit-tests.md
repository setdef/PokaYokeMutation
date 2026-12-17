---
status: proposed
date: 2026-12-17
deciders: The maintainer decided that `pym` reuses its project processes as StrykerJS reuses its workers, and that the release candidate waits for it ([#169](https://github.com/setdef/PokaYokeMutation/issues/169)). The architect chose the options below within that decision.
---

# Each project process runs many red rabbit tests

## Context and Problem Statement

`pym` runs the project's poka-yokes once for each red rabbit. [ADR 0012](0012-every-red-rabbit-test-runs-in-a-clean-process.md) gives each of those red rabbit tests a clean process: on Linux and macOS a child forked from a parent that has loaded the project, and on Windows, which has no `fork`, a fresh process. No process runs a second red rabbit test.

[The Tao](../../../CONTRIBUTING.md#the-tao-of-poka-yoke-mutation) says that `pym`'s behavior differs from a Stryker's only where Ruby can't do what a Stryker does. StrykerJS and Stryker4s run every mutant in a test runner worker that they reuse until the run ends, and restart a worker after a number of runs only when the user sets `maxTestRunnerReuse`. A switch in `pym` reads which red rabbit is active at run time ([ADR 0013](0013-red-rabbits-are-compiled-into-the-code-once-and-switched-on-at-run-time.md)), so a process that has loaded the instrumented code can run another red rabbit's test by setting the active red rabbit. Ruby can reuse a process as StrykerJS does.

A process for each red rabbit test also multiplies what a test leaves behind: in a probe for [#164](https://github.com/setdef/PokaYokeMutation/issues/164), one verification of a Rails app with one Chrome system test left 13 chromedrivers and 13 Chromes running, one for each red rabbit test that ran the system test.

How many red rabbit tests does a project process run?

## Decision Drivers

* `pym` differs from a Stryker only where Ruby can't do what a Stryker does (the Tao).
* A red rabbit counts as rejected only when the poka-yokes really ran against it and one failed (the Tao).
* Windows is supported, and it has no `fork` (ADR 0012).
* A static red rabbit has to be active before its file loads (ADR 0012).
* Every red rabbit test pays the cost of its start, so that cost is multiplied by the number of red rabbits (ADR 0012).
* No process that a project process starts outlives it ([#164](https://github.com/setdef/PokaYokeMutation/issues/164), [#169](https://github.com/setdef/PokaYokeMutation/issues/169)).

ADR 0012's first driver, that correct results come before fast ones, is left out: the Strykers accept that a mutant's result can depend on the mutants their worker ran before it, and the Tao puts faithfulness to them first. No other driver was recorded.

## Considered Options

1. **Reused project processes, as StrykerJS reuses its workers.** A project process loads the project once and runs one red rabbit test after another, with the next red rabbit made active between them, until the verification ends or it has run `max-test-runner-reuse` of them. A red rabbit test that times out ends its process. A static red rabbit's test keeps the fresh process that ADR 0012 gives it, with the red rabbit active before the project loads.
2. **A clean process for every red rabbit test,** as ADR 0012 records: a fork from a loaded parent where Ruby has `fork`, a fresh process elsewhere.

For a static red rabbit, the Strykers weighed other ways inside option 1: StrykerJS reloads the test environment inside its worker before a static mutant and again after it, and Stryker4s marks static mutants `Ignored` and skips them. Whether a Ruby project process can reload the project's code in place wasn't weighed, so option 1 keeps the fresh process.

## Decision Outcome

Chosen: option 1, because Ruby can reuse a project process as StrykerJS reuses a worker, and the Tao allows `pym` to differ only where Ruby can't. ADR 0012 chose option 2 for gains that the Strykers handle another way on purpose. A result that doesn't depend on test order is a guarantee none of them makes, and Minitest already runs a suite's tests in random order by default (`run_order` in minitest 6.1.0's `lib/minitest.rb`), so a suite whose tests depend on each other's leftovers fails under Minitest alone in some orders, and which orders changes from one run to the next. A process whose memory grows with every run is what StrykerJS's `maxTestRunnerReuse` is for, and its description calls a restart "Not recommended unless you are experiencing memory leaks that you are unable to resolve", so a clean process is something the user opts into.

Option 2 lost because it departs from the Strykers where Ruby doesn't force it, makes every red rabbit test on Windows pay for a fresh process, and leaves behind what each red rabbit test leaks, once for each red rabbit.

How it works will be in [docs/contributors/design/loading-and-isolation.md](../design/loading-and-isolation.md) once the code does what this record says.

Confidence: ADR 0013's switches already take effect when the active red rabbit changes at run time, and the probe that ADR 0012 records ran one suite many times in one reused worker on Linux, macOS, and Windows. That probe found that every later run in a reused worker saw what earlier runs had left, and that the worker's memory grew with every run. Unmeasured: how much faster a verification is on each system with reused processes than with a process for each red rabbit test, and whether any red rabbit's status differs between the two.

### Consequences

* Good, because a project process pays for its start once for many red rabbit tests, most of all on Windows, where each red rabbit test now pays for a fresh process.
* Good, because what a test leaves running outlives it only until its process ends, so a verification leaks it once for each process, not once for each red rabbit.
* Good, because a user who knows StrykerJS or Stryker4s finds the same model and the same option.
* Bad, because a red rabbit's result can depend on the red rabbit tests that ran before it in the same process, as it can in the Strykers, and a user can rule that out only with `max-test-runner-reuse` set to 1.
* Bad, because a project process's memory can grow over a long verification, and the user's remedy is `max-test-runner-reuse`.
* Bad, because a red rabbit test that times out costs the next test a new process, which loads the project again.
* Bad for maintainers, because a project process has to reset between red rabbit tests everything that `pym` itself sets for one, such as the active red rabbit and the hits it records, and the isolation adapters, their time limits, the keepers, and the slots in `PYM_WORKER` change from one process for each test to one for many.
* Neutral, because a static red rabbit's test still gets a fresh process, as it does under ADR 0012.

### Confirmation

Nothing checks this yet. The isolation adapters' contract tests will, once the code does what this record says.

## More Information

This record replaces [ADR 0012](0012-every-red-rabbit-test-runs-in-a-clean-process.md) once the code does what it says, and ADR 0012 stands until then. Revisit it if a comparison of the two options on a real suite finds red rabbits whose status differs, or finds that reused processes are no faster on any system.
