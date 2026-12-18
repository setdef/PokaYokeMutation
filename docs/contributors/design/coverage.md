# Coverage analysis

In [coverage analysis](../glossary.md#coverage-analysis), the green rabbit test learns each red rabbit's controls and which red rabbits are static, and the plan turns what it found into red rabbit tests. The parts span the switches, the runtime in each project process (`lib/pym/project_process/runtime/`), the test runner adapters, and the orchestrator's plan and verification, and their doc comments say what each does.

## Hits

Every switch in instrumented code records a hit when its original branch runs while no red rabbit is active: it calls `::PokaYokeMutation::Active.hit` with the IDs of its red rabbits, and the holder passes them to the hit recorder, which puts them in its current bucket. A hit means that the code at the red rabbit's site ran, so a poka-yoke that recorded one would meet the red rabbit's defect if it were active. The test runner adapter tells the recorder when each poka-yoke starts and finishes, which makes that poka-yoke's bucket or the static bucket current, and the loader's hook tells the holder when a file begins to load.

With a red rabbit active, `hit` returns at once, so a red rabbit test pays only for reading the active ID. When the hit limit applies, the green rabbit test also counts each hit, as [The hit limit](loading-and-isolation.md#the-hit-limit) says. Recording a hit while a poka-yoke runs cost about 230 ns on Ruby 4.0, and about 90 ns with YJIT.

## Static hits inside a poka-yoke

A file that the project first loads inside a poka-yoke, rather than from the test helper, runs its load-time code while that poka-yoke runs. If those hits went to the poka-yoke's bucket, a red rabbit in a constant's value or a class body would be planned as a runtime red rabbit, and a static red rabbit made active after its file loaded has no effect, so its poka-yokes would falsely accept it whatever they check.

Loading every file before the first poka-yoke would avoid this, but it changes when the project's files load, and `pym` changes nothing in the project. So the recorder tells a static hit from a runtime one by the call stack: a hit while a poka-yoke runs is static when the stack holds the top-level frame of a file whose load began during that poka-yoke. The check runs only after a file has begun to load during the current poka-yoke, so only projects that load files lazily pay it, a few microseconds for a stack of a test body's usual depth.

In a probe that stopped each of 64 red rabbits at the first run of its switch, the static bucket held exactly the true static red rabbits when every file loaded before the poka-yokes, and the stack check found exactly those when each file first loaded inside one, with Bootsnap in front of the hook and a Rails model autoloaded inside a poka-yoke among the cases.

### The known gap

A hit made on another thread or a fiber while a file loads inside a poka-yoke isn't counted as part of the load, because a thread's or a fiber's stack has no top-level frame. The red rabbit is then planned as a runtime red rabbit whose controls leave out a poka-yoke that depends on the file's load-time values. Counting every hit on another thread as static lost: in a Rails system test, every red rabbit that the server thread reaches would become static, each run through every poka-yoke in a fresh process.

A hit from a Ractor still running when its poka-yoke ends, a hit in a child that a C extension forks with `fork(2)`, and a hit that a forked child writes after its poka-yoke's last drain join the gap.

## Ractors

A hit made in the main Ractor goes straight to the recorder. One made in another Ractor can't: the standard library has no mutable structure that Ractors share, another Ractor can't read Ractor-local storage, and a frozen IO can't be written. So a holder in another Ractor sends each hit to a collector Ractor, which the recorder drains from the main Ractor as each poka-yoke starts and finishes. The collector starts at the project's first `Ractor.new`, so a project without Ractors starts none. The collector needs `Ractor::Port`, which Ruby 3.3 and 3.4 lack; [Known problems on Ruby 3.3 and 3.4](../../reference/supported-rubies-and-systems.md#known-problems-on-ruby-33-and-34) says what happens there.

The holder is a frozen, shareable object behind a constant, because another Ractor raises `Ractor::IsolationError` on a global variable or on a constant that holds an unshareable object.

## Forked processes

A poka-yoke can fork, as `ActiveSupport::Testing::Isolation` does for each test, and the child's hits land in the child's copy of the recorder, which the green rabbit test never reads. Without more, a red rabbit that only the child reaches would have no controls, and one that only that poka-yoke rejects would be missed.

So the green rabbit test's process hooks `Process._fork`, the place Ruby documents for hooking every fork it makes. Each fork gets a separate file, and the child buckets each hit by the child's stack, because only the child's stack holds the frame of a file that loads in the child, and appends each new hit to its file as it records it. The parent reads the files when it drains, and puts each hit in the bucket the child chose. The child writes as it records, not at its end, because a child can end with `exit!`, as Rails' child does, which skips the `at_exit` blocks and doesn't flush a buffer. It opens the file for each line and closes it again, so the project's code never sees a descriptor of it.

Two other ways fell short:

- **A pipe that the parent reads at the end of the poka-yoke.** It deadlocks once a child has written more than a pipe holds: the child waits to write while Rails' parent waits for the child to end.
- **Sending the child's hits as a Ractor's are sent,** for the recorder to judge by the parent's stack. The parent's stack never holds the frame of a load in the child.

## Why not Ruby's `Coverage` library

Ruby's `Coverage` library can report which lines each poka-yoke runs. It gives the wrong controls: in the probe above, it found 61 of the 76 true pairs of poka-yoke and red rabbit, and 35 false ones. Several red rabbits share a line, and a poka-yoke that runs the line may reach only some of them, such as the left side of an `a && b` that stops at `a`. After a clear, it didn't count the body of an endless method again. `oneshot_lines` counts each line only the first time in a process. A hit avoids each of these, because a switch records exactly the IDs of the red rabbits it holds, exactly when the code at their sites runs.

## The green rabbit test

The green rabbit test runs every poka-yoke once, with no red rabbit active, while the switches record their hits, and what it finds goes to the plan in one `GreenRabbitTestResult`.

Where the system has `fork`, it runs in a child of the parent that forks, as a runtime red rabbit's test does, so it runs from the same state that every red rabbit test starts from, and the project loads once for all of them. The child runs the poka-yokes that the parent loaded, in the parent's order. Where the system has no `fork`, it runs in a fresh process.

Each poka-yoke's result crosses to the orchestrator as soon as the poka-yoke finishes, so a crash after a failure still says which poka-yoke failed. The buckets cross once, at the end, so the plan reads them from one place.

## The plan

The plan gives each red rabbit `Ignored` when its file loaded before the loader's hook ([Files that load before the hook](loading-and-isolation.md#files-that-load-before-the-hook)), `NoControls` when no poka-yoke reached it, and otherwise a red rabbit test: through every poka-yoke that accepted the unchanged code for a static red rabbit, and through its controls for any other, with StrykerJS's time limit. It asks about the hook first, because the switches of a file that loaded before the hook never run, so its red rabbits would otherwise get `NoControls`.

A poka-yoke that skips never counts as a control, because it didn't accept the unchanged code and so can't reject a red rabbit. A poka-yoke that skips while a red rabbit is active doesn't reject it, so a red rabbit whose controls all skip is falsely accepted, as StrykerJS counts a skipped test. `NoControls` lost for that case, because the controls do reach the red rabbit, and a status that only `pym` had would be one that the report schema lacks.

### Static red rabbits with `ignore-static`

With `ignore-static`, the plan asks about the static bucket next, and gives `Ignored`, with a reason that says the red rabbit is static, to each red rabbit that is in it and that no poka-yoke that accepted the unchanged code reached. A red rabbit in the static bucket that such a poka-yoke also reached is a hybrid: its switch ran while its file loaded and while a poka-yoke ran. The plan plans a hybrid as any red rabbit that isn't static, through its controls, in a process that has loaded the project, so only the runtime part of the red rabbit takes effect and the static part is ignored. This is how the Strykers treat a hybrid mutant when they ignore static ones, as [the page of the mutation testing elements on static mutants](https://github.com/stryker-mutator/mutation-testing-elements/blob/master/docs/static-mutants.md) says. Two other ways lost:

- **A hybrid in a fresh process, through its controls.** It keeps the red rabbit's whole defect, but costs a process for each hybrid, which the option exists to avoid.
- **A hybrid in a fresh process, through every poka-yoke, as without the option.** It costs a process and every poka-yoke for each hybrid, so the option would spare only the red rabbits that no poka-yoke reached.

A skipped poka-yoke is never a control, so a static red rabbit that only skipped poka-yokes reached has no controls and gets `Ignored` too.

## A red rabbit test that times out

The plan gives each red rabbit test a time limit from StrykerJS's formula: `timeout-factor` times the time that the test's poka-yokes took in the green rabbit test, plus `timeout-ms` and the green rabbit test's time outside its poka-yokes. A static red rabbit's limit comes from every poka-yoke that accepted the unchanged code, and any other red rabbit's from its controls, so `ignore-static` leaves the limit of a red rabbit whose switch never ran while a file loaded as it is. An isolation adapter ends a test that runs past its limit and reports `Timeout`, and that is the red rabbit's status. `pym` doesn't run the test again.

The green rabbit test runs alone, while red rabbit tests run up to `concurrency` at once, and tests beside each other slow each other down. On one Linux computer, a suite that took 19 seconds alone took 60 seconds with 23 copies beside it, past the limit of a red rabbit that the poka-yokes would falsely accept alone. So a verification with a high `concurrency` can report `Timeout`, which counts as detected, for a red rabbit that a verification with a lower one reports as falsely accepted. The user's remedies are a lower `concurrency`, or a higher `timeout-ms` or `timeout-factor`.

StrykerJS, Stryker.NET, and Stryker4s all keep a `Timeout` as the first run gave it, and the Tao allows `pym` to differ from them only where Ruby can't do what they do. Nothing in Ruby forces another way, so `pym` keeps it. These lost:

- **A second run of each test that ended with `Timeout`,** once every other test of its adapter had ended, beside the others that timed out, with its whole limit times a slowdown that `pym` measured just before. The measure ran the poka-yokes of up to `concurrency` of those tests at once with no red rabbit active, and took the largest ratio of a baseline's time to the time of the same poka-yokes in the green rabbit test, at least 1 and at most the number of baselines. It lost because no Stryker does it, which the Tao counts against it where Ruby doesn't force it, and because of its measure: it divided a baseline's whole run time, process start and end included, by only the time of its poka-yokes in the green rabbit test, so a baseline whose poka-yokes took less than a run's fixed cost gave a ratio many times the real slowdown, and the largest ratio set the limit of every red rabbit that ran again. A second run also needed a stage that measured the slowdown, and a fallback for when no baseline gave a ratio.
- **A limit scaled by the number of tests at once.** The slowdown is neither that number nor a fixed share of it.
- **Running the green rabbit test beside copies of itself before the red rabbit tests.** It costs whole runs of the poka-yokes in every verification, also one where nothing times out.
- **A limit on processor time.** It never ends a red rabbit that hangs while it sleeps or waits for input.

## What this design doesn't do

- It doesn't measure line or branch coverage of the project's code. Use SimpleCov or `Coverage` for that.
