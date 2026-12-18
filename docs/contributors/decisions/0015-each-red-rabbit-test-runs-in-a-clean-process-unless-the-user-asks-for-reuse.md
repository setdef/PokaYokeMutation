---
status: accepted
date: 2026-12-17
deciders: The maintainer decided that `pym` offers reused project processes as StrykerJS offers `maxTestRunnerReuse`, with a clean process by default, and that the release candidate waits for it ([#169](https://github.com/setdef/PokaYokeMutation/issues/169)). The architect chose the options below within that decision.
---

# Each red rabbit test runs in a clean process unless the user asks for reuse

## Context and Problem Statement

[ADR 0012](https://github.com/setdef/PokaYokeMutation/blob/6b854a1dab427cfeaf557776a4522aa8032049ec/docs/contributors/decisions/0012-every-red-rabbit-test-runs-in-a-clean-process.md) gives each red rabbit test a clean process: on Linux and macOS a child forked from a parent that has loaded the project, and on Windows, which has no `fork`, a fresh process. StrykerJS reuses each test runner worker for every mutant by default, and StrykerJS and Stryker4s let the user restart a worker after a number of runs with `maxTestRunnerReuse`. A switch in `pym` reads which red rabbit is active at run time ([ADR 0013](0013-red-rabbits-are-compiled-into-the-code-once-and-switched-on-at-run-time.md)), so a process that has loaded the instrumented code can run another red rabbit's test.

StrykerJS's Jest and Vitest runners give each test file of a run a fresh module registry, while Minitest and RSpec load a project's code once in a process and keep it, so a reused Ruby process carries what one red rabbit test leaves into the next.

How many red rabbit tests does a project process run, and who chooses?

## Decision Drivers

* `pym` differs from a Stryker only where Ruby can't do what a Stryker does (the Tao).
* A red rabbit counts as rejected only when the poka-yokes really ran against it and one failed (the Tao).
* Windows is supported, and it has no `fork` (ADR 0012).
* A static red rabbit has to be active before its file loads (ADR 0012).
* Every red rabbit test pays the cost of its start, so that cost is multiplied by the number of red rabbits (ADR 0012).
* No process that a project process starts outlives it ([#164](https://github.com/setdef/PokaYokeMutation/issues/164)).

## Considered Options

1. **A clean process by default, and workers on request.** Each red rabbit test runs in a clean process, as ADR 0012 records. With `max-test-runner-reuse` above 1, or 0 for no limit, as StrykerJS's `maxTestRunnerReuse`, a worker runs red rabbit tests in turn until a red rabbit test times out, it has run that many, or the verification ends: forked from the fork parent on Linux and macOS, and a process started ahead on Windows. While workers run many red rabbit tests, a red rabbit whose code runs more than 100 times as often as in the green rabbit test ends as `Timeout`, as StrykerJS's hit limit does. A static red rabbit always gets a fresh process.
2. **Workers by default, as StrykerJS reuses them,** with `max-test-runner-reuse` to restart them.
3. **A clean process for every red rabbit test, with no option,** as ADR 0012 records.

Inside option 1, fresh workers on every system, as StrykerJS starts them, lost because each restart after a timeout or `max-test-runner-reuse` would load the project again, where a worker forked from the fork parent costs a fork (0.6 to 2.5 ms, as ADR 0012 records).

## Decision Outcome

Chosen: option 1. Option 2 lost because a reused Ruby process carries one red rabbit test's state into the next, which StrykerJS's Jest and Vitest runners clear for every run, so its results change with the order of the red rabbit tests and don't repeat; that is where Ruby can't do what StrykerJS does, so the default differs. Option 3 lost because a user on Windows, where each red rabbit test starts a fresh process, could then never buy the speed that a worker gives, though StrykerJS and Stryker4s offer the option. The hit limit comes with workers for the reason StrykerJS gave in [stryker-mutator/stryker-js#3031](https://github.com/stryker-mutator/stryker-js/pull/3031): a red rabbit that loops would otherwise end a process that runs many red rabbit tests, and its replacement loads the project again.

How it works is in [docs/contributors/design/loading-and-isolation.md](../design/loading-and-isolation.md#workers-of-the-fork-parent).

Confidence: checked against the logs of a throwaway prototype that started each worker fresh, on publicsuffix-ruby, dotenv, i18n, and setdef/RDoculous: two verifications with a clean process for each red rabbit test differed by 0 statuses on dotenv and publicsuffix and by 1, a static red rabbit, on i18n; two with reused processes differed by 10 to 13 on dotenv and by 140 to 222 on i18n. Reused processes ran the runtime red rabbits about 4 times as fast on Linux and 25 to 40 times as fast on Windows (i18n on Windows: 1,406 s and 1,147 s against 37.5 s and 43.7 s), and made RDoculous's whole verification slower on Linux, 1,933 s against 1,480 s, with more red rabbit tests past their time limits. Measured since in `pym`: counting each hit in the green rabbit test raised a hit's recording from 132 to 221 ns on Linux x86_64 with Ruby 4.0.10 (72 to 141 ns with YJIT), paid only when the limit isn't 1, and compiling a switch's call for the hit limit costs about 0.8 µs for each switch in each process that loads its file. Unmeasured: how much faster workers forked from the fork parent make a verification, and memory growth.

### Consequences

* Good, because results stay the same from one verification to the next unless the user asks for workers.
* Good, because a user on Windows can buy the speed of a worker, and a user of StrykerJS or Stryker4s finds the option they know.
* Bad, because with workers a red rabbit's result can depend on the red rabbit tests that ran before it in the same process, mostly as red rabbits rejected that a clean process finds falsely accepted, so the miss rate comes out lower than the poka-yokes earn.
* Bad, because with workers what a test leaves running lives until its worker ends.
* Bad for maintainers, because `pym` carries two isolation models, a clean process and a worker, with a hit limit in the switches, and the isolation adapters' contract tests have to cover both on every system.
* Neutral, because a static red rabbit's test still gets a fresh process.

### Confirmation

The isolation adapters' contract tests: `ForkPerRunContractTest`, `AheadProcessesContractTest`, and `FreshProcessesContractTest` with one red rabbit test for each process, and `WorkersContractTest` and `AheadWorkersContractTest` with workers that have no limit. The workers' tests on each system: `ForkParentWorkersTest` and `WorkerLoopTest` for the workers of the fork parent, and `AheadWorkersTest` and `FreshWatchesWorkersTest` for the workers started ahead. The hit-limit tests: `PlanHitLimitTest`, `HitCountTest`, `HitLimitTest`, `RuntimeRedRabbitTestTest`, `VerdictHitLimitTest`, and `ForkGreenRabbitTestTest`'s `test_the_green_rabbit_test_counts_the_hits_in_its_poka_yokes_when_a_worker_may_run_more_than_one_red_rabbit_test`. The tests that each system's workers get the configuration's limit, and 1 without it: `ForkPerRunReuseTest` and `VerifyAssemblerReuseTest`. And `EndToEndMaxTestRunnerReuseTest`, which runs real Minitest and RSpec suites with a limit of 2 and of 1 on every system.

## More Information

This record replaces [ADR 0012](https://github.com/setdef/PokaYokeMutation/blob/6b854a1dab427cfeaf557776a4522aa8032049ec/docs/contributors/decisions/0012-every-red-rabbit-test-runs-in-a-clean-process.md). Revisit the default if a comparison on real suites finds workers' results that repeat and match a clean process's.
