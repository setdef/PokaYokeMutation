---
status: accepted
date: 2026-12-08
deciders: Not recorded.
---

# Every red rabbit test runs in a clean process

## Context and Problem Statement

`pym` runs the project's poka-yokes once for each red rabbit, each time in the same instrumented code with another red rabbit active. A poka-yoke can leave state behind, so a red rabbit test that starts from another test's leftovers can get a result that depends on what ran before it. A static red rabbit takes effect only when it is active before its file loads. Ruby has no `fork` on Windows.

How does each red rabbit test get a clean process on each system?

## Decision Drivers

* Correct results come before fast ones.
* Windows is supported, and it has no `fork`.
* A static red rabbit has to be active before the project's code loads.
* Every red rabbit test pays the cost of its start, so that cost is multiplied by the number of red rabbits.

No other driver was recorded.

## Considered Options

1. **Fork where Ruby can, a fresh process elsewhere, and no reuse.** Where Ruby has `fork`, a parent that has loaded the instrumented code and the poka-yokes forks one child for each red rabbit test. Where it doesn't, each test gets a fresh process. A static red rabbit's test gets a fresh process with the red rabbit active before anything loads, on every system. No process runs a second red rabbit test.
2. **Reused workers,** as StrykerJS runs them: long-lived processes that switch the active red rabbit between tests.
3. **A fresh process for every red rabbit test,** on every system.

## Decision Outcome

Chosen: option 1, because correct results come before fast ones, and a fork gives the same clean start as a fresh process at about one percent of its cost or less. Option 2 lost because a reused worker carries state from one test into the next: in a probe on Linux, macOS, and Windows, every later run in a reused worker saw what the earlier runs had left, and the worker's memory grew with every run, while forked and fresh processes always started clean. Option 3 lost because a fork from a loaded parent took 0.6 to 2.5 ms in that probe, against 81 to 483 ms for a fresh process, on Linux and macOS, for the two suites measured. How it works is in [docs/contributors/design/loading-and-isolation.md](../design/loading-and-isolation.md#isolation).

Confidence: probes on Linux, macOS, and Windows show that option 1 starts every red rabbit test clean, and the probe above compares all three options.

### Consequences

* Good, because a red rabbit's result doesn't depend on which tests ran before it.
* Good, because a forked child inherits the loaded project, so a red rabbit test on Linux or macOS starts without loading the project again.
* Bad, because every red rabbit test on Windows pays the project's load time.
* Bad, because a static red rabbit costs a fresh process on every system.
* Bad, because a fork costs more as the parent's heap grows.
* Bad, because a forked child ends with `exit!`, so no `at_exit` handler, the project's included, runs in a red rabbit test.
* Bad for maintainers, because there are two isolation adapters to build, test, and keep alike, and Windows needs separate code for time limits and for ending a stuck test.

### Confirmation

The isolation adapters' contract tests.

## More Information

Revisit this decision if Ruby gains `fork` on Windows, or if a way to reset a process between red rabbit tests is shown to leave nothing behind.
