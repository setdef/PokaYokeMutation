# Poka-Yoke Mutation for those coming from Stryker Mutator

![Pym, the red rabbit, bounds across a wooden footbridge over a stream and plants a signpost, toward a far bank with a compass stone, a stack of books, and a lantern.](../images/footbridge.webp)

This page is for you if you have used [StrykerJS](https://stryker-mutator.io/docs/stryker-js/introduction/), [Stryker.NET](https://stryker-mutator.io/docs/stryker-net/introduction/), or [Stryker4s](https://stryker-mutator.io/docs/stryker4s/getting-started/). It lists each Stryker term, status, option, and file beside its counterpart in **Poka-Yoke Mutation**, says where the two count from opposite ends, and lists the Stryker features that `pym` doesn't have. The [Glossary](glossary.md) defines each term of Poka-Yoke Mutation, and [About Poka-Yoke Mutation's use of the Ubiquitous Language of Lean](../explanation/lean-words.md) says why the words differ.

## Concepts

| Stryker Mutator | Poka-Yoke Mutation |
| - | - |
| Mutation testing | [Error-proofing verification](glossary.md#error-proofing-verification) |
| A mutation test run | A [verification](glossary.md#verification), which `pym verify` starts |
| Mutant | [Red rabbit](glossary.md#red-rabbit) |
| A mutator's name | A [language construct](glossary.md#language-construct)'s name |
| Test | [Poka-yoke](glossary.md#poka-yoke) |
| Initial test run, or dry run | [Green rabbit test](glossary.md#green-rabbit-test) |
| The tests that cover a mutant | The red rabbit's [controls](glossary.md#controls) |
| Static mutant | [Static red rabbit](glossary.md#static-red-rabbit) |
| A disable comment, or Stryker4s's `@SuppressWarnings` annotation | [Deviation permit](glossary.md#deviation-permit) |
| Mutation score | 100 minus the [miss rate](glossary.md#miss-rate) |
| Mutation score based on covered code | 100 minus the [miss rate based on controlled red rabbits](glossary.md#miss-rate-based-on-controlled-red-rabbits) |
| The colors of the `high` and `low` thresholds | The [zones](glossary.md#zone) |
| The `break` threshold, and exit code 1 | [`andon`](pym-config-kdl.md#andon), and the pull of the [andon](glossary.md#andon) cord |
| Worker | A process that runs your poka-yokes, numbered in [`PYM_WORKER`](processes.md) |
| StrykerJS's `stryker run` | [`pym verify`](pym-command.md#pym-verify) |
| StrykerJS's `stryker init` | [`pym init`](pym-command.md#pym-init) |

### Miss rates and mutation scores

A mutation score is the share of the mutants that your tests detected, so higher is better. A miss rate is the share of the red rabbits that your poka-yokes [missed](glossary.md#miss), so lower is better. Each miss rate is 100 minus the mutation score that Stryker Mutator would compute from the same red rabbits:

- The miss rate is 100 minus the mutation score, over the same red rabbits: those detected, falsely accepted, or with no controls.
- The miss rate based on controlled red rabbits is 100 minus the mutation score based on covered code. Neither includes the red rabbits with no controls.
- No miss rate includes red rabbits that are `Ignored` or `Pending`, or that end with `CompileError` or `RuntimeError`, as neither of Stryker's scores includes mutants with those states.
- Where no red rabbit is detected or missed, `pym` shows the miss rate as n/a, where Stryker's score is `NaN`.
- Where every red rabbit that counts has no controls, the miss rate based on controlled red rabbits is the whole miss rate, 100%, where Stryker's score based on covered code is 0.

[Statuses, counts, and miss rates](statuses-counts-and-miss-rates.md) has each rule.

### Language constructs and mutators

`pym` simulates errors in 19 language constructs. Fifteen of their names are StrykerJS's mutator names, and you write those the same way in a deviation permit or in [`permit`](pym-config-kdl.md#permit):

- In both: `ArithmeticOperator`, `ArrayDeclaration`, `AssignmentOperator`, `BlockStatement`, `BooleanLiteral`, `CallExpression`, `ConditionalExpression`, `EqualityOperator`, `LogicalOperator`, `MethodExpression`, `ObjectLiteral`, `OptionalChaining`, `Regex`, `StringLiteral`, and `UnaryOperator`.
- In `pym` alone: `NullLiteral`, for `nil`; `NumberLiteral`, for numbers; `RangeOperator`, for ranges; and `SymbolLiteral`, for symbols.
- In StrykerJS alone: `ArrowFunction` and `UpdateOperator`.

The names match, but `pym` simulates errors in Ruby's syntax, so its changes differ from those StrykerJS makes in JavaScript. [Language constructs](language-constructs.md) lists the changes in each.

Stryker.NET's `mutation-level` has no counterpart: `pym` makes every red rabbit it can from the files in scope, and gives the status `Ignored` to those whose language constructs you list in [`permit`](pym-config-kdl.md#permit).

### Deviation permits and disable comments

A deviation permit comment has the grammar of a `// Stryker disable` comment, in a Ruby comment and with other keywords:

| StrykerJS | `pym` |
| - | - |
| `// Stryker disable` | `# pym permit` |
| `// Stryker restore` | `# pym end permit` |
| `next-line` | `next-line` |
| A list of mutator names, or `all` | A list of language construct names, or `all` |
| A reason after a colon | A reason after a colon |

[Deviation permit comments](deviation-permit-comments.md) has the grammar.

## Statuses

Each of Stryker Mutator's mutant states has a status of `pym` as its counterpart. In the JSON log, `mutation.json`, `pym` writes Stryker's names, in the schema that Stryker's tools share.

| Stryker Mutator | `pym` | In `mutation.json` |
| - | - | - |
| `Pending` | [`Pending`](glossary.md#pending) | `Pending` |
| `Killed` | [`Rejected`](glossary.md#rejected) | `Killed` |
| `Survived` | [`FalselyAccepted`](glossary.md#falselyaccepted) | `Survived` |
| `NoCoverage` | [`NoControls`](glossary.md#nocontrols) | `NoCoverage` |
| `Timeout` | [`Timeout`](glossary.md#timeout) | `Timeout` |
| `RuntimeError` | [`RuntimeError`](glossary.md#runtimeerror) | `RuntimeError` |
| `CompileError` | [`CompileError`](glossary.md#compileerror) | `CompileError` |
| `Ignored` | [`Ignored`](glossary.md#ignored) | `Ignored` |

The counts:

| Stryker Mutator | `pym` |
| - | - |
| Detected | [Detected](glossary.md#detected): rejected, or with `Timeout` |
| Undetected | Missed: falsely accepted, or with no controls |
| Invalid | Red rabbits with `CompileError` or `RuntimeError` |

## Options

In `.config/pym/config.kdl` and on the command line, the options of `pym` have names in kebab-case, such as `timeout-ms` for StrykerJS's `timeoutMS`. The [configuration file reference](pym-config-kdl.md) has each option's full description.

| StrykerJS | `pym` |
| - | - |
| `mutate`, `-m` | [`scope`](pym-config-kdl.md#scope), `-s` |
| `testRunner` | [`test-runner`](pym-config-kdl.md#test-runner): `minitest` or `rspec` |
| `testFiles` | [`minitest.test-files`](pym-config-kdl.md#minitesttest-files) or [`rspec.test-files`](pym-config-kdl.md#rspectest-files) |
| `reporters` | [`reporters`](pym-config-kdl.md#reporters) |
| `concurrency` | [`concurrency`](pym-config-kdl.md#concurrency), with the same default and the same percentages |
| `maxTestRunnerReuse` | [`max-test-runner-reuse`](pym-config-kdl.md#max-test-runner-reuse), with 1 as its default where StrykerJS's is 0 |
| `thresholds.high` | [`zone.yellow`](pym-config-kdl.md#zoneyellow): 100 minus `high` |
| `thresholds.low` | [`zone.red`](pym-config-kdl.md#zonered): 100 minus `low` |
| `thresholds.break` | [`andon`](pym-config-kdl.md#andon): 100 minus `break` |
| `timeoutMS` | [`timeout-ms`](pym-config-kdl.md#timeout-ms), in the same formula |
| `timeoutFactor` | [`timeout-factor`](pym-config-kdl.md#timeout-factor), in the same formula |
| `dryRunTimeoutMinutes` | [`green-rabbit-test-timeout-minutes`](pym-config-kdl.md#green-rabbit-test-timeout-minutes) |
| `dryRunOnly` | [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only), with which `pym` also lists the red rabbits with no controls, and pulls the andon cord when the minimum miss rate is over `andon` |
| `ignoreStatic` | [`ignore-static`](pym-config-kdl.md#ignore-static), `--ignore-static` |
| `mutator.excludedMutations` | [`permit`](pym-config-kdl.md#permit) |
| `allowEmpty` | [`allow-empty`](pym-config-kdl.md#allow-empty) |
| `incremental` | [`incremental`](pym-config-kdl.md#incremental) |
| `force` | [`force`](pym-config-kdl.md#force) |
| `logLevel` | [`log-level`](pym-config-kdl.md#log-level), with the same levels |
| `dashboard.project`, `.version`, `.module`, `.reportType` | [`dashboard.project`](pym-config-kdl.md#dashboardproject), `.version`, `.module`, `.report-type` |
| `dashboard.baseUrl` | [`dashboard.base-url`](pym-config-kdl.md#dashboardbase-url), without `/api/reports` |
| `allowConsoleColors: false` | The flag `--no-color`, or `NO_COLOR` in the environment |

Any StrykerJS option that has no counterpart in this table is unknown to `pym`: `pym` stops the verification with [exit status 2](pym-command.md#exit-statuses-of-pym-verify) and prints the option's name.

### Thresholds, the zones, and `andon`

Stryker's thresholds are floors on the mutation score, and `pym`'s are ceilings on the miss rate, so each is 100 minus its counterpart:

- `zone.yellow` is 100 minus `thresholds.high`, and `zone.red` is 100 minus `thresholds.low`. The defaults, 20 and 40, are 100 minus Stryker's 80 and 60.
- `andon` is 100 minus `thresholds.break`. Its default, none, is StrykerJS's `null`: `pym` never pulls the andon cord. Stryker.NET and Stryker4s give `break` a default of 0, which never fails a build either.
- A value equal to its threshold falls on the same side in both. A miss rate of exactly `zone.yellow` is in the green zone, as a mutation score of exactly `high` is green. At a miss rate of exactly `andon`, `pym` doesn't pull the cord, as StrykerJS doesn't exit with code 1 at a score of exactly `break`.
- `pym` accepts only whole numbers for `zone.yellow` and `zone.red`, while StrykerJS accepts fractions for its thresholds. For `andon`, `pym` accepts a fraction too.
- `pym` stops with exit status 2 when `zone.yellow` is above `zone.red`.
- `pym` writes `thresholds.high` and `thresholds.low` into `mutation.json` as 100 minus `zone.yellow` and `zone.red`, so a tool that reads the schema finds the thresholds in Stryker's terms.

For example, for StrykerJS's `"thresholds": { "high": 85, "low": 70, "break": 60 }`, Acme's shop's `.config/pym/config.kdl` has:

```kdl
zone {
    yellow 15
    red 30
}
andon 40
```

### The dashboard's address

StrykerJS's `dashboard.baseUrl` ends with `/api/reports`, as in its default, `https://dashboard.stryker-mutator.io/api/reports`. In `pym`, `dashboard.base-url` is the dashboard's address alone, `https://dashboard.stryker-mutator.io` by default, and `pym` adds `/api/reports` to it. Leave `/api/reports` off a value you copy from StrykerJS. Both send the API key from `STRYKER_DASHBOARD_API_KEY`. With `mutationScore` in `dashboard.report-type`, `pym` sends 100 minus the miss rate.

### Static red rabbits and `ignoreStatic`

`ignore-static` works as StrykerJS's `ignoreStatic` does with `coverageAnalysis` at `perTest`, the way `pym` always finds a red rabbit's controls. Both are off by default.

- Without it, `pym` runs each [static red rabbit](glossary.md#static-red-rabbit) through every poka-yoke that accepted your unchanged code, in a fresh process that loads the project with the red rabbit on, as StrykerJS runs a static mutant through every test and reloads the test environment for it.
- With it, a static red rabbit whose code runs only while its file loads gets [`Ignored`](glossary.md#ignored), as a static mutant that no test covers does in StrykerJS, and it counts toward neither miss rate, as an ignored mutant counts toward neither of Stryker's scores. Its `statusReason` is `This red rabbit is in code that runs once, when Ruby loads its file, and ignore-static is on, so pym doesn't run it through your poka-yokes.`, where StrykerJS writes `Static mutant (and "ignoreStatic" was enabled)`.
- With it, a static red rabbit whose code also runs while a poka-yoke runs, which [Stryker Mutator's page on static mutants](https://github.com/stryker-mutator/mutation-testing-elements/blob/master/docs/static-mutants.md) calls a hybrid mutant, runs through its controls alone, with only its change to what the code does while a poka-yoke runs in effect, as in StrykerJS. In `mutation.json`, `pym` writes `"static": false` for it, where StrykerJS writes `"static": true`.
- StrykerJS warns when it estimates that its static mutants take 40% or more of the time, and on average twice as long as a mutant that isn't static. `pym` doesn't warn. [Read where the time goes](../how-to/speed-up-a-verification.md#read-where-the-time-goes) has a command that adds up the static red rabbits' time from `mutation.json`.
- Stryker.NET has no such option, and with `coverage-analysis` at `perTest` it runs each static mutant through every test. Stryker4s has no such option either, and always gives each static mutant the status `Ignored`.

### Options and features with no counterpart

`pym` has none of these:

| StrykerJS | In `pym` |
| - | - |
| `plugins`, `appendPlugins` | No counterpart |
| `checkers`, `checkerNodeArgs` | No counterpart |
| `ignorers` | No counterpart: use a deviation permit |
| `coverageAnalysis` | No option: `pym` works as StrykerJS does with `perTest`, finding each red rabbit's controls in the green rabbit test |
| `commandRunner` | No counterpart: `test-runner` is `minitest` or `rspec` |
| `buildCommand` | No counterpart |
| `disableBail` | No counterpart |
| `testRunnerNodeArgs` | No counterpart |
| `inPlace`, `tempDirName`, `cleanTempDir` | No counterpart |
| `ignorePatterns`, `symlinkNodeModules` | No counterpart |
| `incrementalFile` | No counterpart: the path is fixed |
| `htmlReporter`, `jsonReporter`, `eventReporter` | No counterpart: the paths are fixed |
| `clearTextReporter` | No counterpart |
| `fileLogLevel` | No counterpart |
| `warnings` | No counterpart |
| `disableTypeChecks`, `tsconfigFile`, `mutator.plugins`, `packageManager` | No counterpart |
| A mutation range, such as `src/app.js:1-11`, in `mutate` | No counterpart |
| The `dots` and `event-recorder` reporters | No counterpart |
| The `progress-append-only` reporter | No counterpart: where standard error isn't a terminal, the `progress` reporter writes a new line at most once every 10 seconds |
| `maxConcurrentTestRunners`, which StrykerJS deprecates | No counterpart: use `concurrency` |

## Files

| StrykerJS | `pym` |
| - | - |
| `stryker.config.json`, `stryker.config.js`, and the other names StrykerJS looks for | `.config/pym/config.kdl`, the only file that `pym` reads its options from |
| `reports/mutation/mutation.html` | `reports/mutation/mutation.html` |
| `reports/mutation/mutation.json`, in the mutation testing report schema | `reports/mutation/mutation.json`, in the same schema |
| `reports/stryker-incremental.json` | `reports/pym-incremental.json` |
| `stryker.log` | No counterpart |

`pym init` writes `.config/pym/config.kdl`, as `stryker init` writes its file, and `pym verify` takes another file's path with `--config-file`, where `stryker run` takes it as its last argument. [The files `pym` reads and writes](files.md) has each path.

## Time and memory beside StrykerJS, Stryker.NET, and Stryker4s

On 2026-12-17, `pym`, StrykerJS, Stryker.NET, and Stryker4s each verified the same program, ported to its language, on the same machine. [`benchmark/strykers/harness/`](../../benchmark/strykers/harness/bench.md) has the program's ports and the scripts that ran and measured them, so you can run the benchmark again.

**The program.** A batch command-line program that summarizes the lines of a web server's access log, written in TypeScript with 311 tests, then ported test for test to Ruby, C#, and Scala, so each port has the same 311 tests. Each tool verified two sizes of it: the program, and the program doubled, with a second copy of the program and of its 311 tests under another name.

**The machine.** An AMD Ryzen 9 7950X (16 cores), running Linux under WSL 2 (kernel 6.18.58) on Windows, with 16 logical processors and 23.5 GiB of memory available to Linux, as `nproc` and `free` report them. Each tool ran with a `concurrency` of 8, three times at each size, and the order of the tools changed from one round to the next. The runs weren't quiet: nobody reserved the machine for them, so other programs on it could run at the same time.

**The versions.**

- `pym`, run from its source after 0.2.2, with each `Timeout` final, as [`Timeout`](statuses-counts-and-miss-rates.md#timeout) describes, on Ruby 4.1.0-preview1, with the Ruby port on Ruby 4.0.10 and minitest 6.1.0. Its runs came later the same day, on the same machine, apart from the other tools' runs.
- StrykerJS 10.1.1, with its Vitest runner and Vitest 5.1.2, on Node.js 26.13.1, with `coverageAnalysis` at `perTest`.
- Stryker.NET 5.2.0, with xUnit 2.9.3, on the .NET SDK 10.0.400, with `coverage-analysis` at `perTest`.
- Stryker4s 1.1.2, as its sbt plugin, with ScalaTest 3.2.20, on Scala 3.9.0, sbt 1.13.2, and Java 25.0.5.1.

**The results.** Each time is the median of the three runs, in seconds from the tool's start to its end, with the fastest and the slowest run in parentheses. The time per mutant is that median divided by every mutant the tool made, ignored ones included. The peak memory is the median of the three runs' peaks, each the most memory that the tool and every process it started held at once, as the sum of their proportional set sizes, sampled every 0.1 seconds. The miss rate is 100 minus the mutation score. In `pym`'s rows, the mutants are red rabbits, and the tests are poka-yokes.

| Tool | Static mutants | Size | Mutants | Static among them | Time (s) | Time per mutant (ms) | Peak memory (MiB) | Miss rate |
| - | - | - | -: | -: | -: | -: | -: | -: |
| `pym` | Run, the default | Program | 1874 | 336 | 19.1 (19.1 to 19.1) | 10.2 | 287 | 4.91 |
| `pym` | Run, the default | Doubled | 3748 | 672 | 39.9 (39.8 to 39.9) | 10.6 | 327 | 4.91 |
| `pym` | `ignore-static` | Program | 1874 | 336 | 10.1 (10.1 to 10.2) | 5.4 | 220 | 3.42 |
| `pym` | `ignore-static` | Doubled | 3748 | 672 | 17.6 (17.4 to 17.6) | 4.7 | 264 | 3.42 |
| StrykerJS | Run, the default | Program | 1540 | 248 | 25.1 (25.0 to 25.1) | 16.3 | 1583 | 5.00 |
| StrykerJS | Run, the default | Doubled | 3080 | 496 | 48.7 (48.7 to 48.8) | 15.8 | 1616 | 5.00 |
| StrykerJS | `ignoreStatic` | Program | 1540 | 248 | 21.8 (21.8 to 21.8) | 14.2 | 1563 | 18.31 |
| StrykerJS | `ignoreStatic` | Doubled | 3080 | 496 | 42.2 (42.0 to 42.3) | 13.7 | 1598 | 18.31 |
| Stryker.NET | Run, without an option to ignore them | Program | 1121 | 182 | 54.4 (54.3 to 54.6) | 48.5 | 1235 | 6.59 |
| Stryker.NET | Run, without an option to ignore them | Doubled | 2242 | 364 | 87.2 (87.1 to 87.3) | 38.9 | 1637 | 6.59 |
| Stryker4s | Ignored, without an option to run them | Program | 986 | 275 | 17.9 (17.9 to 18.0) | 18.1 | 3370 | 2.11 |
| Stryker4s | Ignored, without an option to run them | Doubled | 1972 | 550 | 22.2 (22.1 to 22.2) | 11.3 | 3609 | 2.11 |

**What compares across the tools.**

- The time and the peak memory compare, for this program on this machine, with the count of mutants beside them. From the same program, each tool made a different number of mutants, and a tool that makes more mutants has more to run through the tests. The time per mutant evens out the count, but the mutants themselves differ from tool to tool.
- The miss rates don't compare across the tools, because the mutants differ. They compare between the runs of one tool.
- With `ignore-static`, `pym` ignored the 237 static red rabbits of the program whose code runs only while its file loads, 474 doubled, and ran the other 99, 198 doubled, through their controls alone. Each of those got the status it got without the option: 97 `Rejected` and 2 `Timeout`, 194 and 4 doubled. The 237 ignored ones included 36 that the poka-yokes falsely accepted without the option, 72 of the 474 doubled, so the option lowered the miss rate from 4.91 to 3.42. In those runs' `mutation.json`, only the 237 or 474 ignored ones have `"static": true`.
- Stryker4s always ignores its static mutants, so its times leave out the static mutants that the other tools ran.
- Each of StrykerJS's 248 static mutants in the program was a hybrid mutant: its tests also covered it while they ran. With `ignoreStatic`, StrykerJS ran each one through the tests that covered it, with only its runtime part in effect, and all 248 survived. Without the option, its tests killed 205 of them, so the option raised its miss rate from 5.00 to 18.31.
- Stryker.NET ignored 195 mutants in the program, and 390 doubled, with its filter for blocks already covered, and 61 and 122 of its mutants didn't compile. Stryker4s had 1 and 2 mutants that didn't compile.
- The harness also gives each run's time as a multiple of its dry run, the green rabbit test in `pym`. Those multiples don't compare across the tools: the harness times each tool's dry run between different lines of that tool's output, and takes `pym`'s from the time that `pym` prints for its green rabbit test.
