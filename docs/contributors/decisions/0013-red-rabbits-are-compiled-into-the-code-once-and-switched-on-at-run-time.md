---
status: accepted
date: 2026-12-08
deciders: Not recorded.
---

# Red rabbits are compiled into the code once and switched on at run time

## Context and Problem Statement

`pym` runs the project's poka-yokes once for each red rabbit, and one file can hold thousands of red rabbits. Each red rabbit test has to run the project's code with exactly one red rabbit in effect, from the project's paths and with every line where it was, through whatever libraries the project loads its code with, such as Zeitwerk and Bootsnap. `pym` also has to learn each red rabbit's controls, and which red rabbits are static: a static red rabbit's code runs only while its file loads, so it takes effect only when it is active before the load.

A project's code can also hold ERB templates, which Ruby never loads from a file: an engine compiles a template into Ruby at its first render, in the process that renders it.

How do red rabbits get into the code that Ruby runs, how does `pym` learn their controls and which are static, and how does the instrumented code, and an instrumented template, reach the process that runs it?

## Decision Drivers

* Instrumenting a large file costs little time.
* The project stays as it is: a file's `__FILE__`, `__dir__`, entry in `$LOADED_FEATURES`, backtraces, and line numbers are the project's.
* A red rabbit takes effect, or the verification says that it can't, because a red rabbit counts as falsely accepted only if the poka-yokes really ran against it.
* Each red rabbit's controls, and the set of static red rabbits, are exact.

Only the first driver was recorded with the decision. The other three come from [the Tao](../../../CONTRIBUTING.md#the-tao-of-poka-yoke-mutation), and hold for a template's red rabbits as for a Ruby file's.

## Considered Options

1. **Compile every red rabbit in once, behind a switch, and load the result through a hook.** Every red rabbit of a file goes into the file's code once, each behind a switch that reads which red rabbit is active, and the switches record hits from which come the controls and the static red rabbits. A Ruby file loads through a hook on `RubyVM::InstructionSequence.load_iseq`, which Ruby calls for every file it loads. A template's switches go into its text, inside the Ruby of its tags, and hooks in the project process give each engine the instrumented template in place of the text.
2. **A copy of the project, instrumented, first on `$LOAD_PATH`.**
3. **Hooks on `require`, `require_relative`, and `load`,** prepended to `Kernel`.
4. **Ruby's `Coverage` library for the controls,** cleared and read after each poka-yoke.
5. **For a template, the red rabbit's text chosen when the template compiles,** by a handler that gives each red rabbit test the template with only its red rabbit's change.

Options 2 to 5 each replace one part of option 1. No record weighs putting every red rabbit into the code once against another way of putting a red rabbit into it.

## Decision Outcome

Chosen: option 1. In a probe of 29 poka-yokes against 64 red rabbits, the controls taken from the hits held all 76 true pairs of poka-yoke and red rabbit and no false one, and the static red rabbits taken from them were the same 8 that a probe found by stopping each red rabbit at the first run of its switch.

* Option 2 lost because `__FILE__`, `__dir__`, `$LOADED_FEATURES`, and backtraces then name the copy and not the project, and because Bootsnap's cache keys on a file's size and modification time in whole seconds, so a rewrite of the same size within the same second loads the old code from the cache.
* Option 3 lost because it needs all three hooks, since the files that `require_relative` loads stay uninstrumented with `require` alone, and because a hook prepended to `Kernel` that wraps `require` failed with `NoMethodError` for `super` when it was installed before Zeitwerk or Bootsnap loaded.
* Option 4 lost because it found 61 of the 76 pairs and 35 false ones: red rabbits share lines, and lines went missing after a clear.
* Option 5 lost because the chosen text took effect only in a process that compiled the template, and a child forked from a process that had already compiled it ran the text chosen there. A switch reads the active red rabbit at run time, so it takes effect whether the engine compiled the template before a fork or after it.

How it works is in [docs/contributors/design/mutant-placement.md](../design/mutant-placement.md), [docs/contributors/design/coverage.md](../design/coverage.md), [docs/contributors/design/loading-and-isolation.md](../design/loading-and-isolation.md#loading-instrumented-code), and, for templates, [docs/contributors/design/erb-templates.md](../design/erb-templates.md), which also holds the choices made among ways inside option 1.

Confidence: probes and tests show that option 1 works, for Ruby files and for templates. The probes above are recorded comparisons that support option 1 over options 2 to 5, except that nobody tried option 2 with a Bootsnap cache of its own.

### Consequences

* Good, because every red rabbit test, forked or not, runs the same instrumented code, so a test only sets which red rabbit is active ([ADR 0015](0015-each-red-rabbit-test-runs-in-a-clean-process-unless-the-user-asks-for-reuse.md) rests on this).
* Good, because every line stays where it was, so backtraces and `Method#source_location` show the project's lines.
* Good, because files that aren't instrumented still load through Bootsnap's cache.
* Bad, because instrumented code differs from the project's in a few ways that a poka-yoke can see, and a switch doesn't run exactly as its red rabbit's plain code would at a few kinds of site.
* Bad, because the instrumenter parses each red rabbit's plain code to check that it is valid Ruby, one parse of the whole file for each red rabbit, which is the cost of the largest files.
* Bad, because every hit costs time while a poka-yoke runs.
* Bad, because the hooks change how libraries load code and templates in every project process.
* Bad, because a hit made on another thread or a fiber while a file loads inside a poka-yoke isn't counted as part of the load, so a static red rabbit can be planned as a runtime one and falsely accepted.
* Bad, because a template that an engine without a hook renders stops the green rabbit test.
* Bad for maintainers, because the instrumenter has to know every Ruby construct that can't hold a switch, and every library that renders templates needs a separate hook.

### Confirmation

The instrumenter's site tests, and the loading check in every green rabbit test.
