# Benchmark: pym, StrykerJS, Stryker.NET, and Stryker4s

How do the time and memory of a run of `pym` (Poka-Yoke Mutation) compare with those of StrykerJS, Stryker.NET, and Stryker4s on the same program?

A run's time depends mostly on the project's tests, so different projects in each language don't compare. The same program does, with its tests ported test for test.

## What the benchmark holds

- **One program, `logsum`.** A batch command-line program that summarizes web-server access-log lines, written in TypeScript with full tests (`bench-ts`). It is ported test for test to Ruby (`bench-rb`), C# (`bench-cs`), and Scala (`bench-scala`), so that the four suites hold the same cases and assertions.
- **Four ports with equal tests.** Each port has the same test count, passes, and has 100% line and branch coverage, which each port's configuration enforces. `scripts/check-ports.sh` runs each port's tests with coverage.
- **Two sizes.** The folders without a suffix hold the program once (`x1`). The folders ending in `-x2` hold the program and a second copy of it, with a second copy of its tests, under another name beside the first (`x2`). Doubling the program shows how each tool's cost grows, without a program of 9,000 mutants or more. The `-x2` folders are not in the repository: `scripts/setup.sh` runs `scripts/make_x2.rb`, which writes them from the `x1` ones, and Git ignores them.
- **Four tools, each pinned.**

  | Tool | Version | Test runner | Port's tools |
  | - | - | - | - |
  | `pym` | the checkout this folder is in | Minitest | Ruby 4.0.10 |
  | StrykerJS | 10.1.1 | Vitest 5.1.2 | Node.js 26.13.1 |
  | Stryker.NET | 5.2.0 | xUnit 2.9.3 | .NET SDK 10.0.400, C# 14 |
  | Stryker4s | 1.1.2 | ScalaTest 3.2.20 | Temurin 25.0.5.1, sbt 1.13.2, Scala 3.9.0 |

  Each port's `mise.toml` pins its runtime. `pym` runs from the source in this repository, on the Ruby that `packaging/mise.toml` installs for its Fledge app, and starts the Ruby of `bench-rb` for the tests.

## Settings

Matched across the four tools:

- `concurrency` is 8. It is in `bench-ts*/stryker.config.json`, `bench-cs*/test/Logsum.Tests/stryker-config.json`, `bench-scala*/stryker4s.conf`, and `bench-rb*/.config/pym/config.kdl`. Change it in all four kinds of file together, and use the same value for every tool.
- Each tool mutates the program's source files and leaves out its types file (`types.ts`, `Types.cs`, `Types.scala`, `types.rb`), which holds declarations and no behavior.
- Each tool reports in HTML and JSON, and the JSON report is the one `analyze.rb` reads.
- The Ruby tests skip SimpleCov when `COVERAGE` is `off`, which `measure.sh` sets for `pym`. The tests of the other ports run without coverage in the measured runs.
- Each run starts with no report or cache of an earlier run in the port's folder.

Set per tool, because the tools differ:

- `coverageAnalysis` is `perTest` for StrykerJS, and `coverage-analysis` is `perTest` for Stryker.NET. Stryker4s and `pym` run with the coverage analysis they have by default.
- `scripts/common.sh` turns off the .NET build servers (`MSBUILDDISABLENODEREUSE`, `DOTNET_CLI_USE_MSBUILD_SERVER`, `UseSharedCompilation`) and sbt's server, so that no process outlives a run.

Left at each tool's defaults: the mutators and mutation levels, test timeouts, thresholds, and everything else not named above. Each tool makes its own mutants, so the mutant counts differ between tools. The score is the share of detected mutants (killed or timed out) among detected and undetected ones (survived or without coverage).

The mutants that run only when their file loads (static mutants) run in the `static` configuration. The `ignore-static` configuration runs `pym` with `--ignore-static` and StrykerJS with `--ignoreStatic`. `scripts/plan.rb` plans `ignore-static` runs for those two tools only.

## Run it

The scripts run on one Linux computer. They read `/proc` to sample memory. They need `mise`, and everything else installs through `mise` and each port's package manager. The helper scripts (`*.rb`) use only Ruby's standard library, and run on the Ruby of the repository's `mise.toml`. Run every command from this folder (`benchmark/strykers/harness`).

1. **Give the computer to the benchmark.** Stop every other program and service that uses the processors, memory, or disk while a run is going, including builds, editors, other benchmarks, scheduled jobs, and other users' sessions. A run's time depends on what else runs.
2. **Record the computer.** Write down its processor model and count, memory, kernel, operating system, and the versions that `setup.sh` prints. `setup.sh` prints `nproc`, the processor model, `free -m`, and `uname -r` at the top of `results/setup.log`.
3. **Record what else ran.** `run-set.sh` writes the computer's load average every 5 seconds to `results/loadavg.tsv`, and `measure.sh` keeps the load average at each run's start and end in its `meta.json`. Write down anything else that ran during the runs, and drop or repeat a run that shared the computer.
4. **Install everything and measure.** `bash scripts/run-set.sh --setup SPEC...` writes the `-x2` ports, installs every port's dependencies, and builds `pym`'s app bundle with `scripts/setup.sh` (so that no measured run downloads anything), then runs `scripts/measure.sh` once for each SPEC. A SPEC is `TOOL:SIZE:CONFIG:REP`, such as `pym:x1:static:1`. `TOOL` is `pym`, `strykerjs`, `strykernet`, or `stryker4s`; `SIZE` is `x1` or `x2`; `CONFIG` is `static` or `ignore-static`.
5. **Plan the specs.** `mise -C ../../.. exec -- ruby "$PWD/scripts/plan.rb" x1 1` prints the specs of one repetition at one size, in an order that rotates with the repetition number. Run three or more repetitions of each size, and pass each plan's output to `run-set.sh`.
6. **Summarize.** `mise -C ../../.. exec -- ruby "$PWD/scripts/analyze.rb" "$PWD/results" > results/analysis.tsv` writes one row per run.

`results/` is where every run's output goes. Git ignores it.

## Read the results

Each run has a folder `results/TOOL-SIZE-CONFIG-rREP/` with:

- `meta.json`: the command, start and end times, exit status, and load averages.
- `stdout.txt`, `stderr.txt`, and their `.stamped` copies, which prefix each line with the time it arrived.
- `report.json`: the tool's mutation report.
- `timeline.tsv`: every 0.1 s, the number of processes under the run and their summed RSS and PSS in KiB.
- `processes.tsv`: each process's first and last time seen and its peak RSS and PSS.

`analyze.rb` turns them into one row per run:

- **Time:** `wall_s` is the time in all. `dry_run_span_s` is the time between the two lines of the tool's output that begin and end its initial test run, and `dry_run_reported_s` is the tool's own figure for it where the tool prints one. `multiple` is `wall_s` as a multiple of the dry run (the span where there is one, the tool's figure otherwise). `ms_per_mutant` is `wall_s` for each mutant.
- **Mutants:** the count for each status, and the `score`.
- **Memory:** `peak_pss_mib` and `peak_rss_mib` are the peaks of the whole process tree. PSS shares memory between processes fairly, and RSS counts shared pages in every process that maps them. `test_processes` counts the processes that run tests, and `test_proc_peak_rss_mib_max` and `_median` are the peaks of each one.

A row whose `exit` is not 0 is a failed run: read its `stderr.txt` before using its numbers.

Compare tools at one size and configuration, and compare sizes for one tool to see how its cost grows. Use the median of the repetitions, and look at each repetition's `loadavg_start` and `loadavg_end` for a run that shared the computer.

## Other scripts

- `scripts/check-ports.sh PORT...` runs each named port's tests with coverage, such as `bash scripts/check-ports.sh bench-ts bench-rb-x2`. A `-x2` port exists after `scripts/setup.sh`, or after `mise -C ../../.. exec -- ruby "$PWD/scripts/make_x2.rb" "$PWD"`.
- `scripts/scala-check.sh` runs `bench-scala`'s tests with coverage, and lists each statement no test ran when coverage falls short.
