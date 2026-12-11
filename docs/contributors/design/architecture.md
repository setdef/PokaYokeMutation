# Architecture

**Poka-Yoke Mutation** is several programs, which `lib/` keeps apart, and one pipeline of stages that a verification runs, which meets test frameworks, processes, configuration files, and logs at ports.

**Poka-Yoke Mutation** is a sibling of StrykerJS, Stryker.NET, and Stryker4s, not a plugin of any of them. It shares their concepts, their mutator names as its language constructs' names, the [mutation testing report schema](https://github.com/stryker-mutator/mutation-testing-elements/tree/master/packages/report-schema), the `mutation-testing-elements` HTML component, and the Stryker Dashboard.

## The programs

`lib/pym/` holds one folder for each program that `pym` runs, and a shared kernel:

| Program | Where it runs | What it loads |
| - | - | - |
| The launcher | The project's Ruby, from the gem's `exe/pym` | What starts the app, and Fiddle on Windows |
| The orchestrator | The Fledge app's Ruby | Prism, refract, regexp_parser, ferro-kdl, and ferro-usage_lib |
| The project process | The project's Ruby, inside the project's bundle | The standard library alone |
| The parse worker | The app's Ruby | Prism |
| The live HTML log's server | The app's Ruby | `socket` and `ipaddr` |

The shared kernel holds what more than one program loads: the values that cross between processes, the protocol, the cache of instrumented source, and the generic code for processes and paths. [Loading and isolation](loading-and-isolation.md#two-kinds-of-process) says why the orchestrator never loads the project's code and a project process loads nothing of the orchestrator's.

`.archunit.rb` draws the lines, and `rake architecture` fails a `require_relative` that crosses one:

- Each program requires only the files of its folder, the shared kernel, `namespace.rb`, and `version.rb`.
- The shared kernel requires only the shared kernel's files and `namespace.rb`, and its generic part only the generic part's and `namespace.rb`, so the generic code can't depend on red rabbits.
- The orchestrator's verification requires nothing of its language constructs, and only the instrumentation and the check of construct names do. So the verification works on red rabbits as values, whatever errors made them.

A file that needs something from across a line is in the wrong place, or the thing it needs belongs in the shared kernel.

## The pipeline

A verification goes through these stages, in order, each taking values from the one before it:

```mermaid
flowchart TB
  C["Configure"] --> S["Scope: find the files"]
  S --> I["Instrument: simulate errors and place switches"]
  I --> L["Load, in the project processes"]
  L --> G["Green rabbit test"]
  G --> P["Plan the red rabbit tests"]
  P --> R["Run each red rabbit test in isolation"]
  R --> RE["Report"]
```

- **Configure** reads the configuration file through a config source adapter and merges the command line's options.
- **Scope** selects the files, and a target from an editor can narrow them ([The mutation server](mutation-server.md)).
- **Instrument** runs the error simulator over each file and puts each red rabbit behind a switch ([Language constructs and their errors](mutators.md), [Red rabbit placement](mutant-placement.md)).
- **Load** is the loader's hook in each project process ([Loading instrumented code](loading-and-isolation.md#loading-instrumented-code)).
- **The green rabbit test** and **the plan** find each red rabbit's controls and give each its red rabbit test ([Coverage analysis](coverage.md)).
- **Run** is the isolation adapters ([Isolation](loading-and-isolation.md#isolation)), with the incremental mode in front of them ([Reusing results](reusing-results.md)), and a second run of each test that timed out ([A red rabbit test that times out](coverage.md#a-red-rabbit-test-that-times-out)).
- **Report** is the reporters, which hear every domain event.

`Orchestrator::Verification` runs every stage after Configure, and owns the cache and the isolation adapters for exactly as long as the verification lasts, rather than leaving each stage or adapter to clean up after itself. So no stage can leave a project process running with a red rabbit active, or a folder behind, because it failed or was interrupted at the wrong moment.

The verification, not an isolation adapter, judges a green rabbit test that didn't find a poka-yoke, because that is a fact about the project and not about a system or a framework. With `allow-empty`, the verification also writes the line that says that no red rabbit ran, because a reporter can't tell an empty scope from an empty suite without knowing the option.

### A verification that ends at the plan

With `green-rabbit-test-only`, a verification ends once it has the plan. It hands the reporters `RunEndedAtPlan`, with the result so far of every red rabbit, in place of `PlanReady`, each `RedRabbitTestCompleted`, and `RunCompleted`. A reporter whose output is about a whole verification writes it when it hears one of those three, so it leaves the output of the last one alone without a condition for this end, and so will a reporter that someone adds later. Two other ways lost:

- **`RunCompleted`, with each red rabbit that hasn't run as `Pending`.** Each reporter of a whole log would have to check for it, and one that didn't would replace the log of the last full verification with one whose mutation score is 0.
- **No reporter of a whole log in the verification.** Those reporters refuse a log that they can't write, before the plan. Without them, a verification of this kind would end with status 0 where a full one ends with status 2, and people use it to check a project's setup.

The minimum miss rate is a separate value from the miss rate, with the same interface, so the andon cord compares either one. A `MissRate` that counts each pending red rabbit as detected has the same number, and lost because it can't be told from a miss rate, so the clear-text log would show it in a zone.

## The project's root

On Windows one folder can have two names, its long name and an 8.3 short one such as `RUNNER~1`, which CI's runners give the user's temporary folder. Checked on Windows x64, with Ruby 4.0.10 and with the Ruby of the app, 4.1.0, in a folder reached by its short name: `Dir.pwd` and `File.realpath` keep the short name, `File.expand_path` keeps the short names of the folders above the last one and spells the last one long, and `Dir.glob` of the escaped path gives the long name throughout. A child started with `chdir` to the short name reads the short name from `Dir.pwd` (checked on Windows x64, with Ruby 4.1.0). `Scope::Files` lists with `Dir.glob`, so its paths carry the long name, while `Boundary` compares each with the real path of the root, which keeps the short one. A root under its short name makes that comparison fail: `Boundary` refuses a `scope` pattern inside the root as outside it, and the files of a test runner come with their whole paths.

The root therefore goes by the name that `Dir.glob` lists, because `Dir.glob` lists every file that `pym` handles, whether `pym` lists it or Rails and RSpec do, and a root under another name differs from every file listed inside it. `ListedFolder` works the name out, and every root that `pym` takes from the working folder goes through it. A project process starts in the root, so it reads the same name from `Dir.pwd` without a call to `ListedFolder`. Options that lost:

- **`File.realpath` or `File.expand_path` of the working folder.** Both keep a short name on Windows, so the root would have stayed one.
- **Making each comparison indifferent to the spelling,** in `Boundary` and in every other place that compares paths, by asking the system for each path's long form. Every place that compares would need it, and the next one would meet the same trap. The root is one value that every stage shares, so the one place that makes it is where the fix goes.
- **A walk from the drive with `Dir.children` and `File.identical?`.** It chose `C:/Documents and Settings`, a junction to `C:\Users`, over `C:/Users`.

What this leaves out on purpose: an absolute `scope` pattern that spells the root with its short name is still refused, as outside the root, by the check of the patterns in `Configure`, because `pym` doesn't rewrite a pattern that a user wrote.

## The ports

The core, every stage after Configure and the values they pass, has no code for a particular test framework, operating system, file format, or log format. Where it needs one, it declares a port, an interface named for what the core needs, and adapters implement it. Dependencies point inward: an adapter depends on the core, never the other way.

| Port | Adapters |
| - | - |
| `SharedKernel::Protocol::_TestRunner` | The Minitest and RSpec adapters ([Test runners](test-runners.md)) |
| `Orchestrator::_ConfigSource` | The KDL file |
| `Orchestrator::_Isolation`, `_GreenRabbitTestIsolation`, and `_Isolations` | `ForkPerRun` and `FreshProcesses` ([Isolation](loading-and-isolation.md#isolation)) |
| `Orchestrator::_Reporter` | `clear-text`, `progress`, `json`, `html`, `dashboard`, and the live HTML log |
| `Orchestrator::Incremental::_Mode` | `Off` and `On` |

Ruby has no interface keyword, so a port exists only as an RBS interface in `sig/`, and Ruby checks nothing about it. Steep checks an adapter's signatures against its port only where the code assigns the adapter to a place typed as the port, so each adapter of the gem has such a place in `lib`, and a new adapter goes into it. The contract tests in `test/support/testing/` hold each adapter of a port to the same behavior: each port has a module of tests, and each adapter's test class includes it. The contract tests can't be that place for Steep, because Steep doesn't check test classes.

`_ConfigSource` has one adapter, and stays a port all the same. The configuration file is an edge where the world outside `pym` varies: the file's format has changed once already, from JSON and YAML to KDL, and the KDL adapter reads the file with ferro-kdl, a gem from another project. The contract tests in `test/support/testing/config_source_contract.rb` hold the adapter to what Configure takes from any file, so a test fails there, and not in Configure's tests, when a new format or a new release of that gem reads a file differently.

## Values and events

Every value that passes between stages is a `Data.define` class, immutable and compared by value. The ones that cross between processes also convert to and from JSON, as `SharedKernel::Protocol::JsonValue` says, including how a path or a text that isn't valid UTF-8 crosses. A verification publishes domain events in `Orchestrator::Events`, and hands each to every reporter in order.

### Where the log's text comes from

The `json`, `html`, and `dashboard` logs quote the project's files, and each red rabbit holds offsets into the text that the instrumenter read. So the logs quote that text, which reaches the reporters in `Events::SourcesRead`, before the green rabbit test, and never read a file again when the verification ends: a file edited meanwhile would give a wrong excerpt, or end the verification in a bug report after every red rabbit ran. A test file's text is read once, when the green rabbit test lists the file, and only for a reporter that quotes test files. Two other ways lost:

- **The texts on `PlanReady`,** which comes only after a green rabbit test that found a poka-yoke, and would carry two unrelated facts.
- **The text on each red rabbit,** which would copy a file's text into each of its red rabbits, and send it to a project process with every red rabbit test.

## Text from the project

A terminal acts on control characters: an escape sequence can set its title, move its cursor, or clear its screen. Under [the security rules](../../../CONTRIBUTING.md#security), `pym` treats every line that comes from the project as untrusted, so the text of a poka-yoke's failure, a process's standard error, a poka-yoke's name, and the source go to a terminal with each control character written as an escape. `SharedKernel::Generic::Escaping` is the one place that decides what is a control character.

The text is escaped where it leaves `pym` for a terminal, at the three places that write project text there: the failure messages that end a command, the log's lines on standard error, and the `clear-text` reporter, which paints `pym`'s colors around the project's text and so escapes before it paints. Two other places lost:

- **Where the text comes in.** A poka-yoke's ID and name are what `killedBy` and `coveredBy` refer to and what the JSON log holds, and a log that goes to a file isn't a terminal. Each new kind of text would need another call.
- **The one stream that every byte for a terminal passes through.** It would escape `pym`'s colors and the progress bar's cursor movements too, so each caller would have to say which text to escape, which is the question the three places answer.

## Lines on standard error

The user chooses, with `log-level`, which log messages appear. A stage writes each line in one of three ways, and the code makes it choose: as a log message at a level, as a line that every level writes, or as the status of the stage at work, which the log draws in place on a terminal and takes away. A log message goes out without a timestamp or a level prefix, so it reads like the other lines.

A line is a log message only when the verification it comes with ends normally and can be trusted, as with the warning that the default scope left out ERB templates, a warning about a folder that couldn't be deleted, the line that says the green rabbit test passed, and the dashboard reporter's line that says it sent nothing. Every other line goes out at every level, because it says why the verification ended, what it can't be trusted with, what its results rest on, or what it does on the network: a stop's reason and the signal that caused it, a bug report, the folders that a stopped verification left, what `incremental` stored or reuses, the line before the dashboard upload and the reason it failed, and the lines of the live HTML log. A user who sets `off` to quiet a CI log still has to learn why the build is red, and that a miss rate rests on an earlier verification. Where StrykerJS logs such a line at a level that its option can hide, `pym` doesn't. The [security rules](../../../CONTRIBUTING.md#security) require the line before a network request, so no level hides it.

## Why this isn't an information system

Domain-driven design's tactical patterns, such as repositories, aggregates, and the unit of work, are for software that keeps records for a long time, lets many people change them at once, and keeps each change consistent. `pym` keeps one file at most, the stored results of `incremental`, which a verification reads once, whole, and replaces whole. A verification is a batch computation: it reads the source, the poka-yokes, the configuration, and that file, computes results, and writes logs, and nothing else it holds outlives it. So there is no collection of records to query, no concurrent change to keep consistent, and no transaction to commit. What the design takes from domain-driven design is what applies: a vocabulary shared with the domain, immutable values, domain events, and ports at the edges where the outside world varies.
