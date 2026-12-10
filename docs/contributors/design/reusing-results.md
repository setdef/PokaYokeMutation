# Reusing results

In a verification with `incremental`, `pym` reuses the results that an earlier verification stored, where nothing they rest on has changed. The parts are in `lib/pym/orchestrator/incremental/`, and their doc comments say what each does.

## The rule

A stored result is a claim that the poka-yokes really ran against a red rabbit, and [the Tao](../../../CONTRIBUTING.md#the-tao-of-poka-yoke-mutation) allows that claim only where it is true. A reused result keeps that evidence only while nothing it rests on has changed. So:

- When nothing that `pym` observes has changed, it reuses every stored result, and runs only the red rabbits whose results the file lacks.
- When only test files changed, it decides for each red rabbit ([A change to the test files](#a-change-to-the-test-files)).
- When anything else changed, or with `force`, it runs every red rabbit through the poka-yokes.
- When `pym` can't read the stored file, or reads anything there that it doesn't expect, it runs every red rabbit through the poka-yokes and says why.

When in doubt, `pym` runs the red rabbit through the poka-yokes, which costs time and never truth.

## Where `pym` decides

`pym` decides after the green rabbit test and the plan, for the plan's red rabbit tests alone. The incremental mode either hands those tests to the isolation adapters or gives stored results in their place, and either way each result reaches the reporters as a `RedRabbitTestCompleted`, so neither the reporters nor the code that chooses the exit status can tell that a result was reused, except from its reason.

The green rabbit test always runs, as StrykerJS's dry run does. What it finds is part of the evidence: a change that `pym` can't see in any file, such as one in an environment variable, often changes which poka-yokes control which red rabbits. It also shows that the poka-yokes still accept the unchanged code, which every result needs. Deciding before it lost for both reasons.

The red rabbits that run through no poka-yoke, those with `NoControls`, `Ignored`, or `CompileError`, get their status from this verification's plan and instrumentation. Working them out again costs nothing, so the file holds none of them.

Reuse as an isolation adapter, which "runs" a red rabbit test by giving its stored result, lost: the schedule runs a red rabbit test that timed out again beside a measured slowdown ([A red rabbit test that times out](coverage.md#a-red-rabbit-test-that-times-out)), and a stored `Timeout` is already the final result.

## What `pym` compares

The evidence is a set of fingerprints, each a SHA-256 digest of its parts with each part's length ahead of its bytes, and a fingerprint of the suite. Each member covers one kind of change, so that the line on standard error can say what changed first:

| Member | What it covers |
| - | - |
| `tools` | The Ruby that runs the orchestrator, and the Prism it parses with. The version of `pym` is checked first, before any member is read. |
| `ruby` | The project's Ruby, its path and its version. |
| `options` | Every option but those that shape only the reports or the exit status (`AFTER_THE_RESULTS`). An option added later counts until someone shows that no result rests on it. |
| `scope` | Each file in scope, by its path and the text that the instrumenter read. |
| `loaded` | Each file that the green rabbit test's process loaded, other than the test files, by its path and bytes: the test helper, support files, the project's other files, the gems, and Ruby's library. |
| `green_rabbit_test` | The static red rabbits, and the files that loaded in a poka-yoke or before the hook. |
| `suite` | Each test file by its path and bytes, and each poka-yoke with its status and its red rabbits, in the order they ran. Times and failure messages don't count, because they differ with nothing changed. |

The orchestrator never loads the project's code, so the loaded files come from the green rabbit test's process, which copies `$LOADED_FEATURES` once its poka-yokes have ended and adds the spec files that RSpec loaded with `load`. A path is part of each file's fingerprint, so a project loaded from another folder gives other evidence, which costs reuse and never truth. A file that can't be read never matches another.

These lost:

- **Every file under the project's root.** A Rails app writes `log/test.log` and caches under `tmp/` as its poka-yokes run, so nothing would ever be reused, and the gems lie outside the root.
- **The test files, `Gemfile.lock`, and the Ruby's version.** They miss the test helper, the project's files outside `scope`, and a gem that changed with the lockfile as it was, as one from a `path:` can.
- **Git's commit and a clean working tree,** as Stryker.NET's `since` uses a diff. It needs Git, misses what Git ignores, and counts a change to a file that no poka-yoke loads.
- **Deciding for each red rabbit whatever changed,** as StrykerJS does from the red rabbit's file and its controls. A result rests on more than those: on every file that the code it reaches loads, and on code that a poka-yoke reaches only with the red rabbit active, which the green rabbit test never sees.

## A change to the test files

When the evidence differs only in its suite, and the poka-yokes of the unchanged test files are as the stored verification found them, `pym` decides for each red rabbit. A poka-yoke counts as changed when a test file that it rests on changed, appeared, or went. A red rabbit's stored result stands when none of the poka-yokes that its red rabbit test runs, and none of its controls, changed, and the result fits that red rabbit test. Its red rabbit test would then run the same poka-yokes, in the same order, against the same code. Every other red rabbit runs.

The rule is the same for every status, because each rests on all the poka-yokes of its red rabbit test: a rejection on those before the rejecting one, which may depend on what they left; a false acceptance on all of them; and a `Timeout` on their times in the green rabbit test, which set the limit. A static red rabbit's red rabbit test runs every poka-yoke, so it runs again whenever any test file changed.

Neither test runner reports where in its file a poka-yoke is, and adding one can change the IDs of others in the same file, so a poka-yoke is told by its ID and the files it rests on, and every poka-yoke that rests on a changed file counts as changed.

### What a poka-yoke rests on

A poka-yoke runs code of more test files than the one that defines it. An RSpec example of shared examples defined in one file and included in a group of another runs with the including group's `let`s and hooks, and its ID holds the including file's path. A Minitest test of a module that a class includes runs with the class's `setup`. So each poka-yoke rests on the file that defines it, and:

- an RSpec example also on the file of the top-level group whose path starts its ID;
- a Minitest test also on the files of every test of its class, which share the text of the ID before the method's name. Two classes of one name, as two `describe "Tax"` blocks make, count as one class.

Both come from the green rabbit test's results, so no test runner adapter has to report them. A file that the poka-yokes load and that defines none, such as a test helper, is in `loaded`, so a change to it runs every red rabbit: the list of loaded features doesn't say which file loaded which.

These lost:

- **The file that defines a poka-yoke, alone.** A change to the file that includes shared examples, or to a class whose tests come from a module, would leave stale results reused.
- **StrykerJS's rules,** which reuse a rejection while one rejecting test is unchanged, and any other status while no new test covers the red rabbit. A new poka-yoke that runs before the rejecting one can hang or raise with the red rabbit active, and a false acceptance whose control changed rests on poka-yokes that no longer ran as they did.
- **StrykerJS's diff of each test file.** It needs each test's place in its file, which neither test runner reports.

## A verification of other options

A verification whose options differ from the stored one's, as one whose `scope` selects fewer files, has other evidence, so `pym` runs every red rabbit it selects. The store keeps the stored run of other options beside the new one, and a later verification reuses from the stored run of its own options, so a verification over every file after one over a single file reuses what the last verification over every file stored. Each stored run keeps its own evidence, and a verification compares only with that of its options.

The store keeps a stored run of other options only while the poka-yokes ran the same code in both: the same tools, Ruby, and loaded files. The files in scope are among the loaded files, whichever verification selected them, because the loader serves each through `require`. So a change to the code drops every stored run of other options, which their verification would never reuse anyway.

A verification over fewer files reuses none of the results that one over more files stored for the same red rabbits. An ID numbers one walk of one verification's files, and the suite holds what the green rabbit test found of each poka-yoke only as fingerprints of those IDs, so the verification can't show that its green rabbit test found the same. StrykerJS's merge of every result into one report lost for that reason.

A verification with `force` keeps the stored runs of other options too, without the results of the red rabbits of the files it selects, because the user doubts those results wherever they are stored.

## What is stored, and how

The store keeps, in `reports/pym-incremental.json`, the version of `pym`, the evidence, the result of each red rabbit test that ended `Rejected`, `FalselyAccepted`, or `Timeout`, each with the time of the verification that ran it, and the stored runs of other options. A verification that reuses every result writes nothing, so the next one reuses from the same verifications and gives the same times.

`RuntimeError` isn't stored. It says that a red rabbit test's process ended for a reason outside the poka-yokes' verdict, such as a CI service that signals every process of a job, and nothing in the evidence covers a process. A red rabbit whose test crashes every time runs every time, which costs time and never truth. Matching the reason's text for a signal lost, because a test runner that turns `TERM` into an exit status gives a reason with no signal's name in it.

`pym` writes the whole file under a new name in the same folder and renames it over the old one, so a reader finds the old file or the new one, whole, never half of one. Before the first red rabbit test of a verification that will write the file, `pym` makes and deletes a file in that folder, so a folder that it can't write in stops it before the poka-yokes take their time.

The file lives in the project's folder, so the store reads it as untrusted input, and turns every fault into a reason to run every red rabbit, never into an error. Each stored result must have the shapes that a verification gives it, and must fit one red rabbit test of this plan: the same red rabbit, kind of test, and controls, a stored status, one rejecting poka-yoke among its own for `Rejected`, and no more completed poka-yokes than it runs. A result that someone edited so that it stays well formed and fits, such as a rejection turned into a false acceptance, can't be told apart, and is reused. Anyone who can write the project's folder can change its code too, so no check inside the project can stop that. `Marshal` is forbidden for data from outside the process by [the security rules](../../../CONTRIBUTING.md#security).

## A verification that stops

A verification that a signal stops stores the results of the red rabbit tests that ended before the signal, as StrykerJS does, so that the next one runs only the rest. Every result that came in came from a test that ended before the signal's handler ran, because the handler raises at once wherever the isolation adapters don't defer signals, and they don't give a result while they defer them. A first `Timeout` waits for its second run, so a red rabbit test that hadn't had its second run has no result.

The store writes as the signal's exception unwinds: after the isolation adapter has ended the tests in flight, and before the verification deletes its folders, so that a second Ctrl-C during the deletion comes after the write. The write runs within the cleanup's time limit ([The time limit](loading-and-isolation.md#the-time-limit)). One line on standard error, at every log level, says what it stored.

A verification that an error stops stores nothing. The error may be a fault of `pym`, whose code judged the red rabbit tests that ended too, and an error that the project causes stops every verification at the same place until the project changes, which changes the evidence anyway. Storing after the cleanup, from a reporter that hears `RunAborted`, lost because the write would then wait for the folders' deletion, which a second Ctrl-C skips.

## Marking a reused result

The report schema has no status or field for a reused result, and `pym` keeps the schema's statuses. So a reused result keeps its stored status, and its `statusReason` starts with `Reused from the verification of` and the time of the verification that ran it. The HTML log shows the reason in each red rabbit's details. One line on standard error, before the red rabbits would run, says how many results the verification reuses, from which verifications, and how many red rabbits it runs, and why; no log level hides it, because a miss rate that rests on an earlier verification is something the user has to know ([Lines on standard error](architecture.md#lines-on-standard-error)). The status `Ignored`, as Stryker.NET's `since` uses, lost because it counts toward no miss rate, so a reused verification's miss rate would differ from the one it reuses.

## What it doesn't do

- It doesn't reuse a result across a change to anything but the test files.
- It doesn't tell which poka-yokes of a changed test file changed.
- It doesn't see a helper method that one test file defines and a poka-yoke of another class or top-level group calls, or what a test file sets while it loads.
- It doesn't observe files that the code reads or runs with `load`, code that the poka-yokes reach only with a red rabbit active, the environment, or the computer's speed.
- It doesn't let the user choose the file's path.
- It doesn't keep the results of a verification that an error stops or that `KILL` ends.
