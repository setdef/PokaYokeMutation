# Loading and isolation

Instrumented code reaches a project process through a hook on Ruby's loader, and each red rabbit test runs in a clean process unless `max-test-runner-reuse` is above 1. [ADR 0015](../decisions/0015-each-red-rabbit-test-runs-in-a-clean-process-unless-the-user-asks-for-reuse.md) records why a red rabbit test gets a clean process unless the user asks for reuse, and [ADR 0013](../decisions/0013-red-rabbits-are-compiled-into-the-code-once-and-switched-on-at-run-time.md) why the red rabbits are compiled in once and loaded through a hook, with the ways of loading that lost. The doc comments of each class say what it does.

## Terms

- **Red rabbit test:** one run of a chosen set of poka-yokes with one red rabbit active.
- **Runtime red rabbit:** a red rabbit whose switch runs while a poka-yoke runs, so making it active at any moment before the poka-yoke starts is enough. A [static red rabbit](../../reference/glossary.md#static-red-rabbit) takes effect only when it is active before its file loads.
- **Orchestrator:** the program that each `pym` command runs, in the Fledge app.
- **Project process:** a process that loads the project's code. It runs one of three modes: `fork-parent`, which loads the poka-yokes once and forks a child for the green rabbit test and workers for the red rabbit tests; `fresh`, a process for one red rabbit test or for the green rabbit test; and `ahead`, a worker that starts before its first red rabbit test may start.
- **Parse worker:** a fresh process that the orchestrator starts to parse plain red rabbits. It loads Prism and not the project's code.
- **Slot:** the place that a red rabbit test takes among the tests that run at the same moment, which the project's poka-yokes read from `PYM_WORKER` ([The slot of each red rabbit test](#the-slot-of-each-red-rabbit-test)).

## Two kinds of process

The orchestrator never loads the project's code, and a project process never instruments, plans, or reports. `lib/` holds one folder for each program, the orchestrator, the project process, the parse worker, and the live HTML log's server, and a shared kernel that more than one of them loads, and `rake architecture` fails a `require_relative` that crosses those lines ([Architecture](architecture.md#the-programs)). A project process loads only the runtime, the test runner adapters, and the code of its mode, all of which use nothing outside the standard library, so the project's bundle resolves nothing for `pym`.

### The project's Ruby

Every project process runs the project's Ruby: the one that answers when `ruby` starts by name in the project's root, with the `PATH` that the person started `pym` with. `RubyLookup` starts it and asks for its path and version, once, as a verification starts. Starting it is what makes a version manager work. The `ruby` that a manager puts on the `PATH` is often a program of the manager's, which chooses a Ruby by the folder it starts in, so `pym` gets the Ruby that the person's shell gets, and repeats none of the manager's rules. Every project process then starts from the path that this Ruby gave, so the manager's program runs once and not for each red rabbit test. The orchestrator parses the project's files and plain red rabbits with that Ruby's syntax, so a file reads as the Ruby that loads it reads it.

A person can name another Ruby in `PYM_PROJECT_RUBY` and `PYM_PROJECT_RUBY_VERSION`, and `pym` then starts no `ruby` by name. Every project process has both variables unset. A parse worker keeps them, because it never loads the project's code.

The question runs without `RUBYOPT`, because a file that it names, such as `bundler/setup` for a bundle that isn't installed, can stop a Ruby that is the right one, and a project process reports a broken bundle better ([The bundle](#the-bundle)). It doesn't have a time limit, because a version manager can install the Ruby first, which takes minutes.

Another Ruby fails without an error. In a probe, project processes on the app's Ruby ran a project without a Gemfile against the app's Minitest, and stopped a project with a Gemfile for lack of its gems. These lost:

- **The Ruby that runs the gem's command.** RubyGems starts a gem's command on the Ruby that installed the gem, which isn't the project's when a person installs `pym` once for several projects.
- **The Ruby that a version manager chooses from the project's files,** read by `pym`. Each manager reads different files in a different order, and `pym` would repeat each one's rules.
- **The two variables alone.** Every user would have to set them, for a Ruby that the `PATH` finds.

When the app's Prism doesn't know the syntax of the project's Ruby, the first parse stops the verification with both versions, rather than parsing with another version's syntax.

### The project's `PATH`

Fledge's launcher puts the app's Ruby first on the `PATH` before the app's program runs, by design, so that a command that a program starts by name is the app's own, as under `ruby main.rb` it is the one that the developer's `PATH` found. The setup of the app's bundle then puts that bundle's bin folder before it, as `bundle exec` does. A project process that inherited the orchestrator's `PATH` would start the app's `ruby` and `bundle` where the project's own test command starts the project's, so a poka-yoke that starts one by name would run another Ruby. `RubyLookup` would find the app's Ruby too.

The app's program, `packaging/app/main.rb`, runs the orchestrator in `Bundler.original_env`, so that nothing of the app's bundle reaches a project process, with one exception: the `PATH`. Inside another bundle, as under an outer `bundle exec`, Bundler records the `PATH` from before that bundle, so the `PATH` in `Bundler.original_env` lacks every change made since, and the project's Ruby would be the one from before it. The program takes the `PATH` from `ENV` instead, hands it to `pym` in the environment that `pym` reads, and drops the bin folder of the app's bundle from its front, which leaves the app's Ruby's folder and then the `PATH` that the command was started with. Bundler's setup also drops a second listing of a folder, which changes no lookup, and empty entries at the end of the `PATH`. An empty entry stands for the current folder, so a `ruby` that only such an entry finds is lost.

The orchestrator then takes that `PATH` without its first folder, when that is the folder of the Ruby that runs the orchestrator (`SearchPath`), once, as a verification starts. Every project process starts with that `PATH`: the fork parent, a fresh process, and a worker started ahead, and so each child that the fork parent forks. The folder is the text of `RbConfig::CONFIG["bindir"]`, which is what Fledge's launcher writes (read in Fledge 0.36.0's `runtime/launcher/bundler.c`). If a later Fledge or Bundler writes the `PATH` another way, the gem's check fails: a poka-yoke there starts `ruby` by name ([The check](packaging.md#the-check)).

The other processes that the verification starts keep the `PATH` that the orchestrator has, because none of them looks up a program by it that the project's `PATH` would change: the parse worker and the live log's server start from `RbConfig.ruby`, and need the app's Ruby, a keeper is a `/bin/sh` script that uses only the shell's own commands and, on macOS, starts `RbConfig.ruby`, and the browser's command is `/usr/bin/open` on macOS and Windows' `explorer.exe`, or `xdg-open` elsewhere, which the app's `PATH` still finds, because Fledge's launcher only puts a folder in front.

These lost:

- **A variable that hands over the `PATH`,** set by a program that runs before Fledge's launcher. The gem's command would have to be `pym`'s, for that variable alone.
- **Changing Fledge's launcher** so that it keeps the `PATH`. Putting the app's Ruby first is Fledge's design for every app, and Fledge is outside this repository.
- **The `PATH` that Bundler records** in `BUNDLER_ORIG_PATH`, which `Bundler.original_env` restores. Outside a bundle it has the app's Ruby first too, and inside another bundle it is the `PATH` from before that bundle (read in `bundler/environment_preserver.rb` of the runtime of Fledge 0.36.0).

On Windows, a spawn that sets `PATH` leaves the child one path variable with that value. Checked on Windows x64 with Ruby 4.1.0, on a computer whose environment spells the variable `PATH`: a child started with `PATH` set saw one such variable holding the value, and `test/pym/end_to_end_path_test.rb` passed. Checked on Windows x64 with Ruby 4.1.0 in a process whose environment spells the variable `Path`, which its parent made by unsetting `PATH` and setting `Path`: a child started with `PATH` set saw one such variable, spelled `Path`, holding the value.

### The bundle

The poka-yokes have to load the gem versions that the project locks, however `pym` started, so each project process sets up the project's bundle itself, before anything else loads, and the runtime loads inside the bundle with the default gems, such as `json`, that the bundle resolves. A process looks for a Gemfile as Bundler does for `bundle exec`, and loads `bundler/setup` only when it finds one: with no Gemfile, Bundler's setup still defines a partial `Bundler`, which libraries such as Bootsnap take as a sign of a bundle and then call methods that it lacks. `-rbundler/setup` on each command line lost for that reason, and `RUBYOPT` because Ruby loads the command line's `-r` libraries before those of `RUBYOPT`, so the runtime would load before the bundle.

A Gemfile whose gems aren't installed, or that doesn't parse, is the project's to fix, so the verification stops with status 2 and Bundler's message, not a bug report. The runtime writes the protocol's lines, and it loads after the setup, so the setup can't write a line. Instead the process keeps what the setup raised, loads the runtime outside any bundle, and gives its mode a stand-in test runner whose loading of the poka-yokes raises the kept failure. The green rabbit test is the first project process of every verification, so it is the one that reports it. A probe in the orchestrator before the first project process lost, because it costs a Ruby start with the bundle's setup in every verification, and a bundle that broke after it would still reach a project process.

### What a project process loads

A project process loads the code of its one mode, and loads it while it builds its work, before the loader installs its hook, so no file of the gem comes through the hook. On Windows each file that `require` loads costs about half a millisecond, as the comment at `ProjectProcess::MODES` says. Joining the gem's files into one generated file lost: a project process would run a copy that the tests don't load.

## Parse workers

The instrumenter checks each red rabbit by parsing its plain red rabbit, one parse of the whole file for each red rabbit, and spreads those parses over a pool of parse workers when a file holds enough work to pay for their start. A worker is a fresh process: a forked worker would need a second way for Windows, and Ractors stopped scaling at 4 workers.

A worker runs the app's Ruby, because the Prism it loads holds a library compiled for that Ruby, and parses with the syntax of the project's Ruby, which its command line gives it. It starts without RubyGems or `RUBYOPT`, with the folders of the orchestrator's Prism first on its load path, because RubyGems and the bundle's setup cost most of a start, most of all on Windows.

The pool starts a worker for each share of work that `Pool::WORK_PER_WORKER` sets, one for each processor at most, and parses in the orchestrator when that comes to fewer than two, so a file with little to parse never pays for a worker's start. The comment in `Pool#valid` gives the measurements behind it.

### How a worker gets its plain red rabbits

The source goes to each worker once, and each plain red rabbit as the few patches that make it from the source. The pool splits a file's plain red rabbits into one share for each worker, writes every worker its share in one line before it reads any answer, and then reads one line of verdicts from each worker in turn. A round trip for each plain red rabbit lost: on Windows, Ruby looks at a pipe it waits on every 10 ms at most, while a parse of a mid-sized file takes about 2 ms, so the workers waited most of the time, and a pool needed 4 to 8 workers to beat one process.

A worker writes each verdict as one character as soon as it has it, so the pool sees how far a worker has got. The read's time limit is on how long the worker writes nothing: 100 times the time of one parse of the file in the orchestrator, and at least 30 seconds. A healthy worker writes after every parse, so it never waits on anything that grows with its share, and the comment in `Parsing::Limit.seconds` gives the measurements behind the factor and the floor. A factor for a whole share lost, because it still grows with the share, and a ceiling lost, because no ceiling is both longer than every healthy share on the slowest computer and short enough to help.

## Loading instrumented code

The loader serves instrumented source to Ruby from a hook on `RubyVM::InstructionSequence.load_iseq`, which Ruby calls for every file that `require`, `require_relative`, or `load` loads. The doc comments of `Runtime::Loader` and of `SharedKernel::Protocol::Cache::LookupTable` say how it finds a file.

### The `load_iseq` hook

A file that the hook serves differs from the same file under plain Ruby in one way that a poka-yoke can see: the label of its top-level frames is `<compiled>`, where plain Ruby gives `<top (required)>`, because `RubyVM::InstructionSequence.compile` sets the label and no option changes it. Frames inside the file's classes and methods keep their labels.

### Keeping the hook ahead of Bootsnap

Bootsnap's compile cache prepends a module with a `load_iseq` that doesn't call `super`, and Ruby calls the module prepended last first, so a Bootsnap set up after the hook, as a Rails app's `config/boot.rb` sets it up from the test helper, would serve the original file, and every red rabbit in it would have no effect without an error. Turning Bootsnap's compile cache off doesn't help, because requiring `bootsnap` prepends the module anyway.

So the loader overrides `prepend` on that singleton class, and prepends a new copy of the hook after each later prepend of a module with a `load_iseq`, because Ruby doesn't move a module already among the ancestors. The loading check catches what gets past the override. Three ways fell short:

- **Stubbing `bootsnap/setup`** turns Bootsnap off for the whole project, and misses a project that calls `Bootsnap.setup` itself.
- **Prepending the hook again after the test helper loads** is too late for a Rails app, which loads files while its helper loads.
- **Wrapping Bootsnap's module** depends on a name inside Bootsnap, and misses every other library that prepends a `load_iseq`.

### Code that the project evaluates

A project can read a file and evaluate its text, as a host loads a plugin with `instance_eval(File.read(path), path)`. Ruby compiles the text given to `eval` and its kin without calling `load_iseq`, so the file's original code runs without its switches, never records a hit, and its red rabbits would have no controls while the poka-yokes pass.

So the loader watches every evaluation, with a TracePoint on `script_compiled`, and compares each evaluated text with each instrumented file's text, and the loading check fails the green rabbit test for a file whose whole text an evaluation compiled. It compares texts, not file names: `class_eval(<<~RUBY, __FILE__, __LINE__ + 1)` gives a file's name with text that isn't the file's, and `instance_eval(File.read(path))` gives no name at all. Two texts count as the same once each CRLF is a LF, because `File.read` on Windows reads in text mode. The watch is on only while no red rabbit is active, because only the green rabbit test runs the loading check.

Serving the instrumented source to the evaluation lost: it needs a wrapper around `eval` and its kin, and a wrapper written in Ruby runs the text in the wrapper's frame, where the caller's local variables are gone, which breaks every evaluation in the project. Code that the project compiles with `RubyVM::InstructionSequence.compile` and runs goes unnoticed.

### Files that load before the hook

A project process sets up the project's bundle before it installs the hook, and Bundler evaluates the Gemfile and each gemspec it names as it does. A project that `bundle gem` or `rails plugin new` lays out has a gemspec that requires `lib/NAME/version.rb`, which the default scope selects, so that file has loaded before the hook in every project process, and none of its red rabbits can ever take effect.

The loader records `$LOADED_FEATURES` as it installs the hook, and the loading check gives each instrumented file in that record to the green rabbit test's result, under the path by which the orchestrator knows it, so the orchestrator repeats none of the rules for symbolic links or Windows paths. The plan gives each of that file's red rabbits `Ignored` with a reason, before it asks for their controls ([The plan](coverage.md#the-plan)). `Ignored` says what is true: no poka-yoke ran with the red rabbit, for a reason that isn't the user's choice, and it counts toward no miss rate, as the other Stryker tools keep a mutant that can't take effect and go on. These lost:

- **An error that says to leave the file out of `scope`.** It stopped every project that `bundle gem` lays out, for advice that changes only the log.
- **The hook installed before the bundle's setup.** A red rabbit of the version file would then take effect inside Bundler too, which in a probe rewrote the project's `Gemfile.lock`.
- **Loading the file again through the hook.** It runs the file's code twice, redefining its constants.

A file that loaded without the hook for any other reason, and a file that the project evaluates, still stop the green rabbit test: the first is a fault that can be fixed where it is, and for the second the poka-yokes can reach some of the file's code through the hook and some not.

## Isolation

The isolation adapter that runs a red rabbit test depends on the system and the kind of red rabbit:

| Red rabbit | Linux and macOS | Windows |
| - | - | - |
| Runtime | A worker forked from the loaded parent, by `ForkPerRun` | A worker started ahead, which makes each red rabbit active once its test is released, by `FreshProcesses` with `AheadLaunch` |
| Static | A fresh process with the red rabbit's ID in its environment, by `FreshProcesses` | The same |

### What a fork costs

The cost of a fork grows with the parent's heap: on Linux, the parent's `fork` call took about 0.2 ms at 14 MB and 16 ms at 1 GB, and a fork, `exit!`, and wait about twice that. That is still far less than a fresh start, which loads the project again.

### Workers of the fork parent

On Linux and macOS the fork parent runs each runtime red rabbit test in a worker (`ProjectProcess::Workers`): a forked child that reads red rabbit tests from a pipe of its own (`PipedTests`) and runs each in turn, with its red rabbit made active before its poka-yokes run (`WorkerLoop`), as a worker started ahead does on Windows ([Workers started ahead](#workers-started-ahead)). A worker runs at most as many red rabbit tests as the limit on the fork parent's command line, `max-test-runner-reuse`, StrykerJS's `maxTestRunnerReuse`, where 0 means no limit, which `ForkPerRun` gives `ParentLaunch#call` from the configuration as it starts the parent. At 1, the default, each worker runs one red rabbit test and the parent then ends it, which gives every red rabbit test a clean process, as [ADR 0015](../decisions/0015-each-red-rabbit-test-runs-in-a-clean-process-unless-the-user-asks-for-reuse.md) records.

A worker writes `{"ended":true}` after each red rabbit test, and the parent relays that test's end as it relays the end of a process that exits with 0 (`GivenRun`), so the orchestrator handles a worker's red rabbit test as it handles a child that runs one. A red rabbit test that raises, or runs past its time limit, ends its worker, and the next red rabbit test goes to a waiting worker or to a new fork. A worker holds its slot from its fork to its end, as a StrykerJS worker holds its number, and what its poka-yokes start dies with its process group when the worker ends. Once every red rabbit test of a batch has landed, the orchestrator writes `{"retire":true}`, and the parent ends its waiting workers, so that nothing a worker started holds a slot's database or port while the static red rabbits' fresh processes take the same slots. The green rabbit test still runs in a child of its own.

#### The hit limit

While a worker may run more than one red rabbit test, a red rabbit whose code loops would otherwise run to its time limit, which ends the worker, so each red rabbit test that isn't static also has StrykerJS's hit limit: 100 times as many runs of the red rabbit's code as the green rabbit test made. Past it, the red rabbit's code raises `Runtime::HitCount::Reached`, the worker writes `{"hit_limit":...}` before the test's end, and the orchestrator gives the red rabbit `Timeout`, whatever its poka-yokes did with the error, as StrykerJS checks the hit limit before the tests' failures. The worker goes on to its next red rabbit test.

The green rabbit test counts only when the workers' limit isn't 1, so a verification whose workers each run one red rabbit test pays nothing for the counts. The fork parent learns the limit from its command line, and so does the green rabbit test's fresh process where the system has no `fork`, from the last word of its command line, which `FreshLaunch` appends from the `reuse:` that `AheadLaunch` passes it; each chooses the holder by `ReuseLimit#holder`. The green rabbit test's holder is then `Runtime::Counting`, which counts each hit before it records it. A forked child's green rabbit test starts after the fork parent has loaded the poka-yokes, so a fresh process makes `Counting` its holder only once they have loaded (`Runtime.record_with`): the hits made while the project loads count on no system, and a red rabbit's hit limit is the same on every system. These lost:

- **Counting from the fresh process's start.** A red rabbit whose code runs while the project loads would get a higher limit on Windows than on Linux and macOS.
- **The limit in an environment variable.** Every process that the poka-yokes start would inherit it, and the poka-yokes could read it.
- **The choice in the green rabbit test's line.** The orchestrator would then make the choice that the fork parent makes from its limit, so the rule would live on both sides.

Only hits in the main Ractor of the green rabbit test's process count, and only runs in the main Ractor of the process that made the red rabbit active count against the limit, because another Ractor can't reach the count and a forked child's count never reaches the worker: what runs there runs on to the time limit. A forked child carries the count on and never raises, because its error would fail a poka-yoke of the worker as a rejection would.

A red rabbit's branch of its switch calls `Active.ran` before the red rabbit's code, the one place where a switch runs only while its red rabbit is active, so the switches that aren't active pay nothing in any red rabbit test, and the green rabbit test never reaches the call. These lost:

- **Counting in the switch's condition,** with a holder whose `id` compares and counts. Every switch that runs would call a method in place of Ruby's comparison of two Integers, in every red rabbit test, and every reader of `Active.id` would get something other than an Integer.
- **Counting in every green rabbit test.** On Linux x86_64 with Ruby 4.0.10, counting each ID of a hit took a hit's recording from 132 to 221 ns, and from 72 to 141 ns with YJIT.
- **Instrumented code with the call only when the hit limit applies.** It saves compiling the call, about 0.8 µs for each switch in each process that loads the file, at the price of a setting threaded through the instrumenter and its template sites.

### Workers started ahead

Where the system has no `fork`, a worker is a fresh process, and on Windows a Ruby start with the bundle's setup took 0.7 seconds alone and far longer many at once. So each worker starts ahead: it loads the project while the tests before it run, and its first test doesn't wait for the load. `WorkerLimits` lets one worker start ahead for each processor that the running tests leave free, and no more than `concurrency`, and the orchestrator releases the oldest waiting worker with a line on its standard input whenever fewer than `concurrency` tests run.

A worker runs at most as many red rabbit tests as `WorkerLimits` allows, `max-test-runner-reuse`, where 0 means no limit. At 1, the default, each worker runs one red rabbit test and ends, which gives every red rabbit test a clean process, as [ADR 0015](../decisions/0015-each-red-rabbit-test-runs-in-a-clean-process-unless-the-user-asks-for-reuse.md) records. `CLI::Verify::Isolations` makes the launch ahead with the adapters, before `start` gives them the configuration, so `CLI::Verify::Assembly` gives it the `WorkerLimits` with the configuration's limit, while the fork parent, which starts at `start`, takes its limit there. Giving `ParentLaunch` the limit where it is made, as the launch ahead takes it, lost: its constructor would take a sixth parameter. When a red rabbit test ends in a worker that has room for another, the worker takes the next waiting red rabbit test at once, in the same slot; when none waits, the worker ends, so that no worker holds a slot's database or port while the static red rabbits' fresh processes take the same slots, as the fork parent's waiting workers end. A red rabbit test that raises, or runs past its time limit, ends its worker, and the next red rabbit test goes to a new one.

The test that a worker takes waits in it for its release, behind any worker started ahead that has waited longer, and the worker can end meanwhile, as when a thread that an earlier test started calls `exit!`. So at the release, a worker that has ended gives way to a new one, which takes the test and loads the project after the release (`FreshRun::Resting`), as a waiting worker of the fork parent that has ended gives way to a new fork. Otherwise the test would get a `RuntimeError` that its red rabbit didn't earn. A worker that ends between the look and the release still gives its test that `RuntimeError`, as one of the fork parent's does between the look and the test's line.

A worker loads as the fork parent does, with no red rabbit active, and makes each red rabbit active once its test is released, so a runtime red rabbit's test starts from the same state on every system. It moves the pipe off its standard input before the project loads, so no code of the project's reads a release. The time limits of each test start at its release. Before the first release comes the line that lets every fresh process start ([What a test left on Windows](#what-a-test-left-on-windows)).

The worker's command line holds the paths of its first red rabbit test's files, and the first release, an empty line, releases that test. Each later release is a line that holds a JSON array of the paths of the next red rabbit test's file and of its results file. Sending the whole red rabbit test on standard input lost, because the orchestrator would wait on a full pipe of a worker that is still loading; a line of two paths fits the pipe.

A worker writes each red rabbit test's lines to that test's results file, as every fresh process does, and the orchestrator learns that the test ended when the file holds `{"ended":true}`. `IO.select` doesn't wait on a file, so after each test that ended, the worker closes the file and rings: it writes a line to a pipe that it took off its standard output before the project loaded (`Doorbell`). The ring only wakes the orchestrator to look at the file, so anything that reached the pipe before the worker took it can't change a result. These lost:

- **Looking at the results file for the end on a timer.** Each red rabbit test would wait up to `Timer::POLL_SECONDS` for the look.
- **Writing every line to the pipe, as a forked worker does.** The orchestrator would read a red rabbit test's lines in one way from a worker and in another from every other fresh process.
- **A pipe of its own for the red rabbit tests, as a forked worker has.** Ruby's `spawn` on Windows refused to hand a child descriptor 3: checked on Windows x64 with Ruby 4.1.0, a spawn with `3 => pipe` raised `ArgumentError: wrong file descriptor (3)`.

A worker records the process groups that its poka-yokes start in a folder of its own, which lives as long as the worker, because the folder of each red rabbit test is deleted once its test lands.

A worker that loads beside tests that keep every processor busy slows them more than it saves, as the measurements in the comment at `WorkerLimits#ahead` show, so no worker starts ahead on a processor that a test uses.

### The slot of each red rabbit test

Every process that runs the project's poka-yokes has `PYM_WORKER` in its environment, as every StrykerJS worker has `STRYKER_MUTATOR_WORKER`, so that the poka-yokes can give each test that runs at once a separate database, file, or port. Its value is the lowest slot that no running test holds, so the slots stay below the number of tests at once, and the green rabbit test, which runs alone, has 0. StrykerJS numbers each worker, which runs many mutants in turn; here a worker, which runs one red rabbit test or many, holds its slot from its start to its end, and a number for each process lost because it would grow past any range of ports. `ChildEnvironment` unsets an inherited value, which would give every process the same number.

The fork parent loads the project once and never runs a poka-yoke, so it has no slot, and a value that the project reads while its files load is read once in the parent, and is the same, unset, in every child. The user documentation tells a project to read the variable while a poka-yoke runs. The fork parent chooses its children's slots, because it reaps each child before it reports its end. A fresh process, and a worker started ahead, has its slot from its start, as StrykerJS's workers do. These lost:

- **A fork parent for each slot.** Each would load and hold the project, `concurrency` times over, for projects that read the variable in the wrong place.
- **Stopping the verification when the project reads the variable while it loads.** It would change `ENV` for the project's code, and miss a read through `ENV.to_h` or a C extension.
- **The slot on the line that releases a worker started ahead.** It would leave the variable unset while that worker loads on Windows only.

### The protocol

Each message that crosses between processes is a line of JSON, as `SharedKernel::Protocol::JsonValue` says how a value converts. A forked child writes its lines to a separate pipe, which the fork parent relays to the orchestrator under the test's key, and a fresh process writes them to its test's results file. A process that can't use the project's poka-yokes says why in one line before it ends: they raised while they loaded, the bundle couldn't be set up, or `pym` can't run them, such as a Rails test class that needs a new Ruby process where Ruby has no `fork`. Each stops the verification with its own message.

The orchestrator writes the fork parent's tests without waiting, and reads the parent's lines while a test's line is still on its way, because the parent doesn't read a test while it waits to write a line, and a few tests' lines, each holding the IDs of its controls, fill a pipe. A parent that relays without waiting lost, because it would keep what the orchestrator hasn't read in a project process, and a limit on the line's length would change which poka-yokes a test runs.

### What a red rabbit test's output costs

A red rabbit that loops while it writes can write hundreds of megabytes before its time limit. Nothing reads a test's standard output, and a message shows only the end of its standard error, so standard output goes to the null device, and standard error goes to a pipe that the waiting thread reads as it comes, keeping the last 8 KiB. Keeping files and reading their end lost, because the disk still fills, and `RLIMIT_FSIZE` lost because it limits every file that the poka-yokes write. The fork parent's standard error, which holds only what the project writes while it loads, goes to a file.

### Time limits and kills

| Red rabbit test | Who writes its messages | Who reads them | Who enforces the time limit |
| - | - | - | - |
| A forked child | The child, to a pipe | The fork parent, which relays them | The fork parent |
| A fresh process | The process, to a file | The orchestrator | The orchestrator |
| A worker started ahead | The worker, to each red rabbit test's file, with a ring on a pipe | The orchestrator | The orchestrator |

A test's time limit counts from its first poka-yoke's start, because the plan computes it from the poka-yokes' times in the green rabbit test, and a process's start isn't a poka-yoke's. A process has a fixed limit for starting and loading its poka-yokes, and one that passes it hasn't run a poka-yoke, so its status is `RuntimeError`, never `Timeout`, which counts as detected. A process that `pym` ends on Windows exits with status 0, as one that Ruby's `KILL` ends does there, so a test's `Timeout` comes from the record of its limit alone.

A Ctrl-C at the terminal reaches every process on it in the terminal's process group, and a test process that got it would raise `Interrupt` in the project's code and run its `ensure` clauses with the red rabbit active. So each test's process starts in a separate group, and only the orchestrator ends it, with `KILL`: on Windows, a new process group is how Windows keeps a console's Ctrl-C out.

No thread waits on a test's process, in the orchestrator or in the fork parent: one thread in each waits on every pipe at once with `IO.select` and reaps each process without waiting. A waiting thread lost for three reasons. A thread made where signals are deferred, as `Process.detach` makes one, takes neither `Thread#raise` nor `Thread#kill`, and Ruby waits for its threads as it exits, so `pym` would outlive a second Ctrl-C. A waiter for the fork parent, which ends only when its standard input ends, would keep `pym` running for good. And RuboCop's `ThreadSafety/NewThread` refuses a new thread in `lib`. Asking each process in turn lost, because it wakes the orchestrator for every process whether or not anything happened. The wait rests on two facts, checked on Linux, macOS, and Windows: `IO.select` returns when the process at a pipe's other end exits, and Ruby never closes a standard stream's descriptor, so only a poka-yoke that moves its standard error ends the pipe while the process runs on.

Both adapters watch a process by the same rules, in `SharedKernel::Generic::Processes::Watch` and `Watches`, because when a finished test leaves its set and how a stop handles an error have to come out the same on both sides. The sides differ only in how they read a pipe.

#### Time that passes while no test ends

A reporter that writes by the clock, such as the `progress` reporter's lines in a log, can only write when something calls it, and while one test runs for a long time nothing does. The verification therefore gives both adapters a `Processes::Pulse`, which is due every second, and publishes `Events::PulseBeat` each time an adapter finds it due. Each adapter ends its `IO.select` when the pulse is due, as it does for a process's time limit, and calls the pulse after the wait. No thread comes into it, for the reasons above.

The pulse goes to each adapter's constructor, and `ForkPerRun` hands it to `ParentLink` with each wait for the fork parent. Passing it to `run_all` lost, because every class that forwards `run_all` would carry an argument that it has no use for. The event carries no time, because a reporter that writes by the clock has its own clock, which a test can set. The beats also come during the green rabbit test and before the plan, and a reporter that has nothing to say then ignores them.

#### A process that Ruby no longer has

Ruby can lose a child, so that every wait for it raises `Errno::ECHILD`. On Windows an interrupt that reaches a wait at the wrong moment makes Ruby close the child's handle without its status; on Linux and macOS, other code that reaps children, or a process that ignores `SIGCHLD`, as the project's code can make the fork parent do, has the same effect. A process that Ruby lost has ended, so `pym` counts it as reaped, with a status that has neither an exit status nor a signal, and kills nothing more by its ID, which may be another process's. Such a test is `Rejected` when a poka-yoke failed, `Timeout` when it ran past its limit, and `RuntimeError` otherwise. `FalselyAccepted` would be a guess without an exit status, and a bug report would end a whole verification for Ruby's fault.

On Linux and macOS, a green rabbit test whose status the fork parent lost means that the project's code reaps children or ignores `SIGCHLD` in the parent, and then no red rabbit test's status can be learned either, so the verification stops there and says what to change. Resetting `SIGCHLD` in the parent lost, because it changes the project's behavior.

#### What a verification left in its group

On Linux and macOS, `pym` kills each test's process group as the test ends, so that what the poka-yokes started dies with the test. That kill can come only after the reap, and once a group has no member left, the system may give its ID to a new group. So a keeper leads each group: a shell script, `keeper.sh`, that starts before the test's process joins the group, stays unreaped until the group's last kill, and so keeps the ID the group's. The keeper's standard input is the lifeline of the process that started it, a pipe whose write end only that process holds, so the keeper kills its group once that process ends, however it ends, `KILL` included: nothing of a verification outlives `pym`, and nothing of a forked child outlives the fork parent.

The keeper starts first, because a `KILL` that lands between the start of a test's process and its keeper's start left both running in probes. These lost:

- **Asking whether a process has ended without reaping it.** Ruby has no `waitid`, and Fiddle, which could call it, is a bundled gem that a project's bundle needn't hold.
- **Killing the group when the test's pipe ends.** It would kill a test whose poka-yoke moved its standard error.
- **A keeper that starts the test's process as its child.** Only a process's parent can reap it.
- **Linux's signal on a parent's death.** Ruby has no method for it, macOS lacks it, and it reaches only the one process.

The orchestrator never signals the groups of the fork parent's children, because it doesn't reap them and can't know whether a child's ID is still its group's; each child's keeper watches the fork parent's lifeline instead.

#### A child forked during the kill

macOS lets a child that a group member forks while a kill of the group goes through escape the kill, which made a test of `pym`'s fail about one time in four in a probe. So on macOS the keeper, once its input ends, starts Ruby, which leaves the group and kills it again and again until a kill finds nothing in it that runs (`Processes::Sweep`). Only a running member can fork, and a child that escapes is in the group before its parent dies, so once nothing runs, nothing has escaped. Ruby can't do that from inside the group, and a shell can't leave its group, so the shell starts Ruby. In probes on Linux, no such child escaped, and a sweep there would never end, because Linux reports a kill as sent while a member waits to be reaped. Killing a fixed number of times, or a keeper that is Ruby from its start, lost: the first still lets a late child escape, and the second holds several times the memory for the whole test.

#### Groups that a test's code starts

A process that a poka-yoke starts with `pgroup: true` leads a group of its own, which the kill of the test's group misses: selenium-webdriver starts chromedriver so on Linux and macOS, and Chrome and its helpers join chromedriver's group. So every project process records the ID of each process that its code starts with `pgroup: true`, or `0`, through `Process.spawn`, `Kernel#spawn`, or `IO.popen` (`ProjectProcess::NewGroups`), in a file named for the ID of the test's process, which a fork of that process keeps recording in (Rails' isolated tests and parallel workers fork), as each spawn returns. Whoever reaps the test's process, the orchestrator for a fresh process and the fork parent for a forked child, kills each recorded group right after the test's own group (`RecordedGroups`), at the test's end and at its time limit alike. The spawn is left as the code asked for it, so the project sees the group it asked for. `KeptGroup` does the kills, and `ChildProcess` decides when.

In a probe on macOS with Rails 8.1.4.1, selenium-webdriver 4.55.0, ChromeDriver 159, and headless Chrome 159, a verification whose system test drove Chrome ended every chromedriver and every Chrome with its red rabbit test, both when the test ended and when each of 9 ran past its time limit, where it had left 13 of each running before. On Linux and macOS `RecordedGroups` kills by the group's ID, which can pass to another group once the recorded group has no member left, and the reaper, which isn't the recorded process's parent, can't hold it as a keeper holds the test's group. So the record is read and deleted once, and its kills follow the kill of the test's group at once. These lost:

- **Turning `pgroup: true` into the test's own group.** The project would see another group than it asked for through `Process.getpgid`, and code that kills its child's group by the child's ID would kill nothing.
- **A session for each test, swept by session.** It lists every process at each test's end, 10 ms on Linux and 45 to 77 ms with `ps` on macOS in probes, takes the controlling terminal from the test, needs another keeper, and still misses `Process.setsid` and a daemon's double fork.
- **Walking the test's descendants by parent ID.** It lists every process at each test's end too, and misses what a test that crashes leaves, whose children the system has given to another parent.
- **Asking the driver to quit, as Capybara's `at_exit` block does.** It runs code that an `at_exit` block runs, with a red rabbit active, and in a probe Chrome's renderers outlived the quit.
- **A marker in the environment, scanned after each test.** It reads the environment, secrets included, of every process of the user, and on macOS `ps` can't read the environment of a hardened program, Chrome's among them.
- **cgroups, a subreaper, or a PID namespace.** None is there for every user on every Linux, and macOS has none.

### What a verification left on Windows

Windows has no process groups to kill. There the orchestrator joins a job object before it starts any process, with `JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`. Windows puts every process that a process in the job starts in the same job, and closes the orchestrator's handle as it ends, however it ends, and then ends every process in the job, never by a process ID. The handle stays open for as long as the orchestrator lives, because closing it would end the orchestrator too.

The calls go through Fiddle, which loads only on Windows and never in a project process. These lost:

- **Assigning each process to the job after its start.** `Process.spawn` can't start a process suspended, so it could start others before it joined.
- **A job that each project process makes for itself.** Its calls would load Fiddle in a project process.
- **`taskkill /T` once the orchestrator ends.** It finds a tree by parent process IDs, which miss a process whose parent has ended and can reach one whose recorded parent's ID Windows gave out again.

`Job::SYSTEM`, the orchestrator's job, is made as its file loads, which loads Fiddle. So it is in `job/system.rb`, which only the orchestrator loads, and not in `job.rb`, which a project process loads too, inside the project's bundle, where Bundler refuses a `require` of a Fiddle that the bundle doesn't lock.

The job starts with the orchestrator, so it doesn't reach the gem's command, a Ruby that waits for the app ([Two Rubies](packaging.md#two-rubies)). When that Ruby is killed, the app isn't, and the verification goes on to its end. Checked on Windows x64 with the gem that Fledge 0.36.0 writes: 10 seconds after a `KILL` of the command's Ruby, the app, a project process, and a process that a poka-yoke had started still ran, and the app wrote its log 63 seconds later; 2 seconds after a `KILL` of the app, all of them had ended. On Linux and macOS the app replaces the command's process, so a `KILL` of the command is one of the app.

#### What a test left on Windows

Each project process has a job of its own as well, inside the orchestrator's, so that what its poka-yokes start ends with its test, as a kill of its process group ends it on Linux and macOS. `ProcessGroup::JobHeld` makes the job, with `JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`, before the process starts, puts the process in it once `Process.spawn` returns, ends every process in it when the test ends, and closes it once nothing more of the test can be killed, the moments at which a process group is killed and its keeper reaped elsewhere. Windows puts each process that a process in a job starts in that job, whatever group it asks for, and lets a process be in a job inside another. In a probe on Windows x64 with Ruby 4.1.0, a test's process started a headless Chrome and a Ruby in a group of its own: without the job, both outlived the test; in the job, Chrome ran with its 14 to 17 processes in it, and `TerminateJobObject` ended all of them, in 4 of 4 runs. Making, filling, and ending a job cost 1 to 3 ms for each test, almost all of it the end. A worker started ahead keeps its job until it ends, so what one of its red rabbit tests starts runs on through the next, as it does in a forked worker's group.

The orchestrator takes each process into its job by a handle that `OpenProcess` gives for the process's ID. Windows ignores the two lowest bits of a process ID (checked on Windows x64 with Ruby 4.1.0: IDs 25292 to 25295 opened process 25292), so a made-up ID, such as one that a test's stand-in gives, can open another process, which the job's end would then kill. So the orchestrator checks the handle's ID with `GetProcessId` (`ProcessGroup::JobTake`), and refuses another process. When Windows refuses a step, the start stops with `Job::Refused`, because `pym` couldn't end what the test starts; a process that its job refused is killed and reaped by its own ID first. Windows refuses a process that has ended as well, and a process can end before its job takes it, as one that fails at once does, so `JobTake` asks whether the process has ended before it calls the refusal one. It waits up to a second for the answer, because a process that has just exited can be refused before its handle signals the end. In 3 runs of 480 starts of a process that exits at once, on 8 threads, on Windows x64 with Ruby 4.1.0, a look without waiting raised `Job::Refused` (error 5) once, and a wait of a second never did. The orchestrator's job holds a process from its first instruction, so whatever the process starts before its own job takes it, a moment after `Process.spawn` returns, ends when `pym` ends.

`Process.spawn` can't start a process suspended, so the process runs before its job takes it, a moment after the spawn returns. So every fresh process, the process of a static red rabbit, of the green rabbit test, or a worker started ahead, waits for a line on its standard input before it loads the project's code, and the orchestrator writes the line once the process is in its job; Linux and macOS get the line too, so the protocol is one on every system. Bundler sets up the project's bundle before the wait, and evaluates the Gemfile and each gemspec as it does, so a process that they start and leave running ends only when `pym` ends. These lost:

- **The line before the bundle's setup.** The setup runs as `project_process.rb` loads, which the tests load in their own process, where a wait on standard input would block them.
- **A wait in the fork parent.** It runs only where the system has groups, whose keeper holds the group before the process starts.

Ending the process alone, and the rest when `pym` ends, lost: what one test leaves running, such as a server on a port or a browser, can change the result of the tests after it.

### The name of the temporary folder

`Cleanup::TemporaryFolders` makes each temporary folder of a verification with `Dir.mktmpdir`, and each parse worker's standard error file is a `Tempfile`. Both go where `Dir.tmpdir` says, which on a Windows CI runner is under an 8.3 short name such as `RUNNER~1`, and `pym` keeps that spelling. [The project's root](architecture.md#the-projects-root) takes the name that `Dir.glob` lists, because a glob lists every file `pym` handles for the project. These paths need no such change: each is a path that `pym` made, and every use of it takes it as made. `pym` joins a file name to it, or hands it to a process as an argument (the cache to each project process, the page to the live log's server, a run's folder to the fork parent), and the process opens the files by it. Nothing lists a temporary folder and compares what the listing returns with the folder's path, which is what failed for the root.

Checked by reading each caller of `TemporaryFolders#make` and of `Tempfile`, and on Windows x64 with Ruby 4.1.0: a verification of the sample project, with `TMPDIR` set to the short name of a long-named folder, gave each red rabbit its status and left no file in the folder. A change that compares a path in the temporary folder with a listed one has to take the name `Dir.glob` lists for the folder first, as the root does.

## Stopping a verification

A signal stops a verification through the exception that Ruby raises for it, and each frame's `ensure` ends the processes and deletes the files that the frame owns. The cleanup is therefore over before any code that rescues the exception runs, so what the person who pressed Ctrl-C sees has to come from the signal's handler.

### The first signal

`pym`'s handler on `INT`, `TERM`, and `HUP` starts the cleanup's time limit, writes one line that says what the command does now and what a second signal does, and raises the signal's exception with `Thread#raise`. The isolation adapters defer signals while they end a process or hold one they have just started, and a `raise` from the handler would raise at once even there; `Thread#raise` queues the exception until the deferral ends, while the line is still written at once. A command tells the handler what a stop does, because only the command knows; for a command with nothing to clean up, the handler writes only a line break. The program sets the handlers, not `Orchestrator::CLI`, so tests that run the command in parallel in one process never replace each other's.

On a terminal, the line starts on a new line, because the terminal has echoed `^C` and the progress bar may still be on its line. Where the terminal shows a stage's status line instead, the handler erases it, and the line takes its place. Writing through the log lost, because the log doesn't exist before the command reads its configuration, and it would draw the status again below the line.

### The time limit

The cleanup may take 30 seconds from the first signal: 10 seconds of the fork parent's grace, which a stuck parent takes before it is killed, and 20 for deleting files. Past that, `pym` deletes no more folders, and lists those it left. `Cleanup::TemporaryFolders` applies the limit, because every folder of a verification is made and deleted there. The limit covers deletion and not the waits for processes, which end with the grace and `KILL`, and the wait for the fork parent runs where signals are deferred, where `Timeout`'s exception would wait too.

### The folders a verification left

When a signal ended the verification, `Cleanup::LeftFolders`, a reporter that the verification adds after the others, writes a line for each folder that is still there as it hears `RunAborted`, so the lines come after the progress bar and before `Stopped by INT.`. They go out at every log level, because a folder that stays is a fact the user can act on. Looking in the temporary folder for names that start with `pym-` lost, because it would find the folders of another verification running at the same time.

## What this design doesn't do

- It doesn't clear what a red rabbit test leaves in a worker before the worker's next red rabbit test: with `max-test-runner-reuse` above 1, the next one starts from it, as ADR 0015 accepts.
- It doesn't start a static red rabbit's process ahead.
- It doesn't fork on Windows.
- On Windows, it doesn't end when the gem's command is killed.
- It doesn't give each forked child a separate value for what the project read from `PYM_WORKER` while the fork parent loaded it.
- It doesn't make, empty, or delete a database, a file, or a port for a slot.
- It doesn't run on Ruby implementations other than CRuby.
- It doesn't turn Bootsnap off or change its settings.
- It doesn't find an instrumented file that a `load` reaches through a symbolic link with a base name that no instrumented file has.
- It doesn't notice an evaluation of part of a file's text, or one in another Ractor or in a forked child.
- It doesn't keep the fork parent's pipe from a process that a C extension forks with `fork(2)`. While such a process lives, the orchestrator can't see the parent end, so a stop waits out the parent's grace.
- It doesn't stop killing a group on macOS while anything in it still runs.
- On Linux and macOS, it doesn't end a process that a poka-yoke started and that left the test's group another way, as with `Process.setsid`, a daemon's double fork, or a C extension's spawn. When `pym` itself is killed, a group that a poka-yoke started with `pgroup: true` outlives it.
- It doesn't learn how a process ended once Ruby has lost it.
