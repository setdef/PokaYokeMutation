# Test runners

The `SharedKernel::Protocol::_TestRunner` port has two adapters, for Minitest and for RSpec, each of which runs chosen poka-yokes in a project process. The port's doc comment holds its contract, and [The ports](architecture.md#the-ports) says where it fits.

## What every adapter shares

An adapter loads in a project process, so it uses only the standard library and the test framework, and refers to the framework only once the project's files have loaded it. The project's bundle therefore chooses the framework's release.

So each adapter depends on parts of its framework that only some releases have, and checks the release first: as soon as the framework has loaded, `FrameworkRelease` reads the constant that the framework defines for its version and refuses a release outside the requirement with `SharedKernel::Generic::UnsupportedError`. The project process reports that refusal as one it can't run, and the orchestrator stops the verification with its message alone. Without the check, a project that locks Minitest 5 would reach a method that Minitest 5 lacks, and `pym` would report a `NoMethodError` as a bug in itself. Three other ways lost:

- **The orchestrator reading `Gemfile.lock`.** A project may have no lockfile, or run with a bundle that its environment chose, and the orchestrator runs outside the project's bundle. The process that loaded the framework knows which release it got.
- **Testing for the method.** It can't name the release in its message, and passes a release that has the method and behaves otherwise.
- **Turning the `NoMethodError` into a message.** It waits until the poka-yokes run, and hides a `NoMethodError` that is a bug in the adapter.

The requirement has an upper bound because the next major release may change what the adapter depends on. Raise the bound only after checking the new release against the lists below.

The test-file patterns reach a project process in the test runner's recipe, on its command line, and the adapter expands them in the project's root. An environment variable lost because it would show the patterns to the project's poka-yokes and every process they start, and a list of files expanded by the orchestrator lost because Windows limits a command line to 32,767 characters, and the orchestrator and the adapter would each keep a copy of how a pattern matches files. A value of `minitest.test-files` or `rspec.test-files` replaces the default, so that both options work alike. rspec's default is no list of patterns but the files that the `rspec` command loads when none is named, which a list can't add to. Minitest's default is the two patterns in `MinitestRunner::FILES`, which a list could have added to. A pattern that starts with `!` leaves out what the patterns before it selected, as it does in `scope`. The adapter can't load the orchestrator's code, so both read the patterns with `SharedKernel::Generic::ProjectPaths::SelectedPaths`, which the shared kernel holds for that reason.

## Minitest

Minitest has no public way to run one chosen test, and Minitest 6 has no built-in way to stop at the first failure, so the adapter depends on some of Minitest's internals and supplies the stop itself.

### Running a chosen poka-yoke

The adapter runs each chosen poka-yoke with `Minitest::Runnable.run_suite` and a filter that matches only its method, with a stand-in for the parallel executor around it. The other ways all ran a test that Minitest itself would skip, ran a `parallelize_me!` test outside its turn, broke minitest-hooks, or gave back only a pass or fail:

| Way | Abstract class's test | `parallelize_me!` test | minitest-hooks test | Results |
| - | - | - | - | - |
| `klass.new(name).run` | Ran, though Minitest never runs it | Ran in its turn | Raised `FrozenError` | That test's result only |
| `Runnable.run(klass, name, reporter)` | Didn't run | Didn't run in its turn | Raised `FrozenError` | Every result, through the reporter |
| `Minitest.run` with `--include` | Didn't run | Ran in the executor's threads | Ran | Only `true` or `false`, and a printed report each time |
| `run_suite` with a filter, and the stand-in executor | Didn't run | Ran in its turn | Ran | Every result, through the reporter |

`Minitest.run` also needs the list of classes that `minitest/autorun` runs at exit, which the adapter empties so that a project process that exits normally doesn't run the suite again.

The adapter depends on these parts of Minitest 6, which Minitest documents unless the list says otherwise:

- `Minitest::VERSION`;
- `Minitest::Runnable.runnables`, which it reads and empties;
- `runnable_methods` on each class;
- `Minitest::Runnable.run_suite(reporter, options)`, with a `Regexp` in `options[:include]` that matches the method's name;
- `Minitest::Runnable.run(klass, method_name, reporter)`;
- a reporter's `prerecord`, `record`, and `passed?`, and a result's `name` and `result_code`;
- a result's `to_s`, for the message, which Minitest marks as internal;
- `Minitest.seed`, `Minitest.parallel_executor`, and `Minitest.backtrace_filter`, which it wraps while a result becomes a message;
- the job `[klass, method_name, reporter]` that a `parallelize_me!` class hands the parallel executor, which Minitest marks as internal.

### A poka-yoke's ID

A poka-yoke's ID is its class's name and its method's name joined by `#`, as Minitest prints it. The plan, the log's `coveredBy` and `killedBy`, and the stored results of `incremental` key on it, and the orchestrator chooses a red rabbit test's poka-yokes by it in another process, so each ID has to stand for one poka-yoke, the same in every process. Minitest doesn't keep the name to one test: two `describe "Tax"` blocks with one `it` text make two classes of one name with one method's name, and the report schema requires a unique `id`.

So only a poka-yoke that shares its name with another gets its file at the end of its ID, in brackets, as Minitest writes the place of a failure. Every other ID stays as it was, so a suite that ran before keeps its IDs and its stored results. Two namesakes in one file can't be told apart by anything Minitest prints, so the adapter refuses them with a message that says what to rename. These lost:

- **Keeping one of the two,** as StrykerJS's map keeps the later. The other would judge no red rabbit, so a red rabbit that only it rejects would be falsely accepted.
- **The file in every ID.** Every suite's IDs would change, and every stored result with them.
- **A number for each namesake, or the file and the line.** A poka-yoke's ID would change when another file, or a line above it, changed, and an ID in a log or a stored result would then name another poka-yoke.

### Rails

`parallelize` sets Minitest's parallel executor to one that drops the tests it gets until `Minitest.run` starts it. The adapter never calls `Minitest.run`, and its stand-in executor takes the place of Rails' around each poka-yoke, so each runs once, in its turn.

`ActiveSupport::Testing::Isolation` runs each test of a class that includes it in a separate process. Where Ruby has `fork` and `NO_FORK` isn't set, Rails forks, and [Forked processes](coverage.md#forked-processes) says how the child's hits reach its poka-yoke. Otherwise Rails starts `ruby $0 -nClass#test`, and a new Ruby process loads the project's code without the loader's hook, so no red rabbit would be in it and `pym` would report a red rabbit test that never saw its red rabbit. So the adapter refuses, by name, a class that includes Rails' `Subprocess` module, as the poka-yokes load. Asking `Process.respond_to?(:fork)` lost because it misses `NO_FORK`.

## RSpec

RSpec's public way to run one chosen example goes through `RSpec::Core::Runner.run`, which loads the spec files each time. The adapter loads them once, in the parent that forks, and runs examples in the children, so it depends on some of RSpec's internals.

### Loading the examples

The adapter sets RSpec up with `Runner#setup`, the step the `rspec` command takes, so RSpec reads the project's options and requires what they list, such as the spec helper from `.rspec`, before the spec files. An example's ID is RSpec's `id`, such as `./spec/cart_spec.rb[1:2]`, which RSpec gives each example from its place among its file's groups, so every process that loads the same files gets the same IDs. A full description can repeat and can be empty until the example runs, and a file and line can hold several examples.

The adapter tells RSpec the spec files by writing them into the options that `ConfigurationOptions` has merged, and sets `--pattern` to RSpec's default, which begins with `**`, so RSpec doesn't gather other spec files from the current folder. Adding the files to the arguments lost because `SPEC_OPTS`, which RSpec reads last, would replace them, and a name that starts with `-` would read as an option. A pattern that matches a folder raises `LoadError`, because RSpec loads every file of a folder.

### The formatters' code

The adapter takes every `--format` and `--out` out of the options before RSpec applies them, because RSpec opens a formatter's `--out` file when it makes the formatter, which empties a file of the project's. The `rspec` command still loads each formatter's class, with what its file requires, before the first example runs, and a spec can come to use what the command loaded without requiring it: `BaseFormatter`, which the formatters `progress`, `documentation`, `html`, `json`, and `failures` are built on, requires `stringio` as it loads. So once the spec files have loaded, `Formatters#load` finds the class of each formatter that the options list, or of the default formatter when they list none, with `Formatters::Loader#find_formatter`, the method RSpec calls to find a class before it makes the formatter. For a class that isn't defined, `find_formatter` requires the file named after it, as it does for the `rspec` command. Three other ways lost:

- **Requiring `stringio`.** It covers only the formatters built on `BaseFormatter`, and loads `stringio` for a project whose formatters aren't built on it, where a spec that uses `StringIO` fails under the `rspec` command. It also keeps a copy of what rspec-core's files require, which a release can change.
- **Letting RSpec make the formatters, writing to the null device.** Each formatter's `initialize` would run, which in a project's formatter can do anything, and RSpec would hand the formatters every message and deprecation it reports while the examples run.
- **Copying `find_formatter`'s names for RSpec's formatters.** A second copy of them, and of how RSpec finds a project's formatter, would drift from RSpec's.

The `rspec` command loads a formatter that the options list while it applies them, before the spec files, and the default formatter once they have loaded. The adapter loads both once the spec files have loaded, so code that runs as a spec file loads can't use what a listed formatter loads.

### Context hooks around each example

The adapter runs each chosen example inside a separate run of the `before(:context)` and `after(:context)` hooks of its groups. If the chosen examples of a group shared one run of its hooks, an example that depends on a sibling's leftovers would pass in the green rabbit test and fail in a red rabbit test that left the sibling out, which would count as rejecting the red rabbit.

### Running a chosen example

| Way | Loads the specs once | Runs the IDs in the given order | Context hooks | The project's formatters |
| - | - | - | - | - |
| `Runner.run` with the IDs, in each child | No | No: RSpec's order | Once for each group | Run, and write their files |
| `Runner#run_specs` with the world's examples cut down | Yes | No: RSpec's order | Once for each group | Run, and write their files |
| `Example#run`, with each group's context hooks run by hand | Yes | Yes | Copied from `ExampleGroup.run` | None |
| The top-level group's `run`, with the world's examples cut down to one, and the adapter's reporter | Yes | Yes | Around each example | None |

The adapter uses the last way. Running `Example#run` by hand would copy the part of `ExampleGroup.run` that runs context hooks, which rests on more internals, and ones that change more often.

The adapter depends on these parts of rspec-core 3.13, which are public unless the list says that rspec-core marks them `@private` or keeps them internal. `steep/rspec.rbs` declares them:

- `RSpec::Core::Version::STRING`;
- `RSpec::Core::ConfigurationOptions.new(args)` and its `options` hash, with the keys `:formatters`, `:dry_run`, `:default_path`, `:files_or_directories_to_run`, and `:pattern`, which the adapter changes before RSpec applies them;
- `RSpec::Core::Runner.new(options)` and `#setup(err, out)`;
- `Configuration#default_formatter`, `Configuration#formatter_loader`, `@private`, and the loader's `find_formatter`, which rspec-core keeps private;
- `RSpec.world.example_groups`, `@private`;
- `ExampleGroup.descendants` and `.descendant_filtered_examples`, both `@private`;
- `RSpec.world.filtered_examples`, `@private`, which the adapter writes, and `ExampleGroup.reset_memoized`, `@private`;
- `ExampleGroup.run(reporter)`;
- `RSpec::Core::Reporter.new(configuration)`, `#register_listener`, and the `example_started` and `example_finished` notifications;
- `Example#id`, `#full_description`, `#metadata[:absolute_file_path]`, and `#execution_result`, with its `status` and `exception`;
- `metadata[:execution_result]` and the instance variable `@exception` of an example, both internal, which the adapter resets before each run;
- `Configuration#with_suite_hooks` and `Configuration#loaded_spec_files`, both `@private`;
- `RSpec.world.wants_to_quit`, which the adapter clears, and `RSpec.world.non_example_failure`, `@private`, which it reads and clears.

## What the adapters don't do

- Neither runs its framework's reporters or formatters, the project's included, so a plugin's report or a formatter's file isn't written, and RSpec doesn't save example statuses to `example_status_persistence_file_path`. The RSpec adapter loads the formatters' code all the same, as [The formatters' code](#the-formatters-code) says.
- Neither lists a test that another test defines while it runs.
- The Minitest adapter doesn't run a class that includes `ActiveSupport::Testing::Isolation` where Rails would start a new Ruby process for each test, as on Windows.
- The Minitest adapter doesn't tell apart two poka-yokes of one class name and one method name in one file; it refuses them.
