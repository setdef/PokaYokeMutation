# Changelog

Each release of **Poka-Yoke Mutation** has a section in this file, which lists what changed in that release for the people who use `pym`. The Unreleased section lists what is on `trunk` and in no release yet. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.4.1] - 2026-12-29

### Fixed

- Inside another bundle, as under `bundle exec` with a `Gemfile` that lists `pym`, `pym` uses the `PATH` that you started it with, so your poka-yokes run on the `ruby` that this `PATH` finds. Before, it used the `PATH` from before that bundle, so a change that you had made to the `PATH` inside it didn't count, and your poka-yokes could run on another Ruby with no message.

## [0.4.0] - 2026-12-29

### Added

- Each release has a gem with no platform in its name, `pym-VERSION.gem`, for computers that `pym` doesn't have a gem for. It doesn't have `pym` in it: installing it stops, and says how to list the platforms that `pym` has a gem for. With it, a project whose `Gemfile` lists `pym` can lock such a platform.

### Changed

- **Breaking:** the gems for Linux end in `-gnu`: `pym-VERSION-x86_64-linux-gnu.gem` and `pym-VERSION-aarch64-linux-gnu.gem`. Before, they ended in `x86_64-linux.gem` and `aarch64-linux.gem`. Change the name wherever you download one, such as in a CI workflow or in the `asset_pattern` of a `mise.toml`. On Linux, a project whose `Gemfile` lists `pym` needs RubyGems 3.3.21 or later.
- **Breaking:** the gem holds the `pym` command and no library, so Ruby code can't `require "pym"`.
- The man page and the shell completions are in the `libexec/app` folder of the gem's folder. `gem contents pym` lists their paths. If your shell loads a completion script from the gem's folder, change its path.
- On Windows, when the Ruby that runs the `pym` command is killed, as with Task Manager, the verification goes on to its end. Before, it ended too. To end it, end `Pym.exe` instead.
- **Breaking:** `pym` runs your poka-yokes on the `ruby` that your `PATH` finds in your project's folder, as your shell does, so one installed `pym` serves projects on different Rubies. Before, it ran them on the Ruby that had installed `pym`. If that was another one, put your project's Ruby first on your `PATH`, or set `PYM_PROJECT_RUBY` to its path and `PYM_PROJECT_RUBY_VERSION` to its version. When your `PATH` doesn't find a `ruby`, or that `ruby` fails, `pym verify` and `pym serve` stop with exit status 2 and say what to do.

## [0.3.0] - 2026-12-29

### Changed

- **Breaking:** on ARM64 Linux, `pym` needs glibc 2.39 or later, which Debian 13, Ubuntu 24.04, and AlmaLinux 10 have. Before, it ran on glibc 2.28 or later, as it still does on x86_64 Linux. On an older ARM64 Linux, stay on version 0.2.8.

## [0.2.8] - 2026-12-22

### Changed

- On Windows, the error for an ERB template in scope ends with a `scope` line to add to a configuration file that doesn't set `scope`.
- When a reporter can't write its log because a file stands where a folder of the log's path has to be, `pym` names that file. For any other cause, it gives the system's reason without the details that Ruby adds.

## [0.2.7] - 2026-12-18

### Fixed

- On Windows, `pym` goes on when a process of your project exits at once, as one does that fails as it starts. Before, `pym` could stop the verification with `Windows refused to put a project process in its job (error 5)` for such a process.

## [0.2.6] - 2026-12-18

### Fixed

- On Windows, the error for an ERB template in scope advises a `scope` that selects the files that the default `scope` selects, without templates. Before, the `scope` that it advised also selected test files.

## [0.2.5] - 2026-12-18

### Added

- `pym` has the option [`max-test-runner-reuse`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-config-kdl.md#max-test-runner-reuse), with the flag `--max-test-runner-reuse`, as StrykerJS has `maxTestRunnerReuse`: how many [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) one process runs through your [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke), one after another, or 0 for no limit. It is 1 by default, so that each red rabbit runs in a process of its own. Above 1, a red rabbit's poka-yokes start from what the red rabbits before it in the same process left behind, which can change its status, and a red rabbit whose code runs more than 100 times as often as in the [green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#green-rabbit-test) gets [`Timeout`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#timeout), as with StrykerJS's hit limit. On Windows, a limit above 1 spares a load of your project for each red rabbit that a process runs after its first.

## [0.2.4] - 2026-12-18

### Added

- `pym` makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from the Ruby in the tags of ERB templates, the files in [scope](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#scope) whose names end in `.erb`, and runs them through the [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke) that render each template through ActionView, Tilt, Erubi, Herb, or ERB. `pym` never changes a template's file. The default `scope` selects the templates in `lib/` and `app/`, so a verification of a Rails app has its views' red rabbits too, which can change its [miss rate](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate). A [deviation permit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#deviation-permit) comment in a template goes in a Ruby tag or in an ERB comment tag, as in `<%# pym permit next-line all %>`. `pym` doesn't make red rabbits from a template whose tags Herb can't read or whose Ruby Prism can't parse: it names the template in a warning and goes on. When your code renders a template through another engine, `pym` stops the verification in the [green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#green-rabbit-test) with exit status 2 and names the template.

### Changed

- On Windows, `pym` stops with exit status 2 when an ERB template is in scope, the default `scope` included, because Herb, which finds a template's tags, doesn't install there. Before, `pym` left the templates that the default `scope` selects out with a warning. Leave templates out with the pattern `"!**/*.[eE][rR][bB]"` after your other `scope` patterns.

## [0.2.3] - 2026-12-18

### Changed

- `pym` runs each [red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) through its [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke) once, and a [`Timeout`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/statuses-counts-and-miss-rates.md#timeout) from that run is final. Before, `pym` ran each red rabbit with `Timeout` through its poka-yokes a second time, with its time limit widened by how much the processes running at once slowed one another, and the second run gave the red rabbit its status. With a high `concurrency`, a red rabbit that its poka-yokes would falsely accept if they ran alone can get `Timeout`, which counts as [detected](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#detected), so the [miss rate](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate) can come out lower. [How to set the time limits for red rabbits and the green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/how-to/set-time-limits.md#if-red-rabbits-get-timeout-on-a-slow-machine) has what to do.

## [0.2.2] - 2026-12-17

### Added

- `pym` has the option [`ignore-static`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-config-kdl.md#ignore-static), with the flags `--ignore-static` and `--no-ignore-static`, off by default. With it on, `pym` gives each [static red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#static-red-rabbit) the status [`Ignored`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#ignored) and doesn't run it through your [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke). An `Ignored` red rabbit doesn't count toward either [miss rate](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate). A red rabbit whose code also runs while a poka-yoke runs isn't `Ignored`: `pym` runs it through its [controls](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#controls).

### Fixed

- On Linux and macOS, `pym` ends each process that your poka-yokes start in a new process group, with `pgroup: true` to `Process.spawn`, `Kernel#spawn`, or `IO.popen`, when the process that ran them ends. selenium-webdriver starts chromedriver and Chrome this way for a Rails system test. Before, such a process ran until you ended it.
- On Windows, `pym` ends each process that your poka-yokes start, such as the browser of a Rails system test, when the process that ran them ends. Before, such a process ran until `pym` ended.

## [0.2.1] - 2026-12-17

### Fixed

- Each process that runs your [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke) starts with the `PATH` that you started `pym` with, so a poka-yoke that starts `ruby` or `bundle` by name runs the one that it runs under your test command. Before, it ran the Ruby that comes in the `pym` gem.

## [0.2.0] - 2026-12-14

### Removed

- The `x86_64-linux-musl` and `aarch64-linux-musl` gems, for Linux with musl, such as Alpine, are gone. `pym` comes as a gem for five platforms: `x86_64-linux`, `aarch64-linux`, `arm64-darwin`, `x64-mingw-ucrt`, and `aarch64-mingw-ucrt`. [Supported Rubies, test runners, and systems](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/supported-rubies-and-systems.md#systems) lists the systems they run on.

## [0.1.6] - 2026-12-12

### Fixed

- On Windows, `bundle exec pym` runs in a project whose bundle doesn't lock `fiddle`, such as one whose `Gemfile` lists only `pym`. Before, every `pym` command there stopped with `cannot load such file -- fiddle/import (LoadError)`.

## [0.1.5] - 2026-12-12

### Added

- `pym` makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from pattern matching and flip-flops. In the [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct) [`ConditionalExpression`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#conditionalexpression), a pattern match with `in` becomes `true` and `false`, and `pym` drops each alternative of a pattern written as `A | B`, in turn: `paid = (order.status in :paid | :shipped)` becomes `paid = (order.status in :shipped)` and `paid = (order.status in :paid)`. In [`RangeOperator`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#rangeoperator), a flip-flop's `..` becomes `...`, and its `...` becomes `..`.
- `pym` makes red rabbits from `nil`, in a 19th language construct, [`NullLiteral`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#nullliteral): `nil` becomes `"pym was here!"`, so `@coupon = nil` becomes `@coupon = "pym was here!"`.

### Changed

- A [`SymbolLiteral`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#symbolliteral) red rabbit keeps the kind of name that its symbol has: `:@total` becomes `:@pym_was_here`, `:@@total` becomes `:@@pym_was_here`, `:$total` becomes `:$pym_was_here`, and `:Total` becomes `:PymWasHere`. Before, each became `:pym_was_here`, for which Ruby raises `NameError` in a call such as `instance_variable_get`, where the call returns `nil` for a misspelled name of the right kind, such as `:@totl`. So your poka-yokes can falsely accept some of these red rabbits that they rejected before.

## [0.1.4] - 2026-12-12

### Added

- `pym` makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from symbols, in an 18th [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct), [`SymbolLiteral`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#symbolliteral): a symbol becomes `:pym_was_here`, spelled to fit where it stands, so `self.status = :paid` becomes `self.status = :pym_was_here`, and `notify(customer, via: :email)` becomes `notify(customer, pym_was_here: :email)`.
- In [`StringLiteral`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#stringliteral), `pym` makes red rabbits from a string written as a hash key with `=>`: `rates = { "SAVE10" => 0.1 }` becomes `rates = { "" => 0.1 }`.
- In [`CallExpression`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#callexpression), `pym` replaces with `nil` a `yield`, and a `super` with no argument list, that is a whole statement.

## [0.1.3] - 2026-12-12

### Added

- `pym` makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from numbers, in a 17th [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct), [`NumberLiteral`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/language-constructs.md#numberliteral): an integer, float, rational, or imaginary number other than zero becomes a zero of the same kind, and a zero becomes a one, so `retries = 3` becomes `retries = 0`, and `line_items[0]` becomes `line_items[1]`.

### Fixed

- Your RSpec [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke) can use what RSpec's formatters load without requiring it, such as `StringIO`, as they can under the `rspec` command. Before, a poka-yoke that used `StringIO` without requiring it rejected your unchanged code under `pym`, a [false alarm](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#false-alarm), and the verification ended with exit status 2.
- When you give RSpec a formatter that it can't find, as with `--format` in `.rspec`, `pym` stops with exit status 2, as the `rspec` command stops. Before, `pym` ignored the formatter. [Poka-yokes that don't load](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/how-to/fix-a-verification-that-cant-finish.md#poka-yokes-that-dont-load) has what to do.

## [0.1.2] - 2026-12-11

### Added

- `pym` has the option [`green-rabbit-test-only`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-config-kdl.md#green-rabbit-test-only), with the flags `--green-rabbit-test-only` and `--no-green-rabbit-test-only`, off by default. With it on, `pym` ends a [verification](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#verification) after the [green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#green-rabbit-test), without running a [red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) through your [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke). It lists each red rabbit with [no controls](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#nocontrols), gives the lowest [miss rate](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate) that a full verification can come to, as in `Miss rate at least 17.24%`, and pulls the [andon](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#andon) cord when that miss rate is over `andon`. It doesn't write the JSON or HTML log, send a log to the Stryker Dashboard, or read or store the results of `incremental`.

### Fixed

- `pym` checks that it can write the JSON log and the HTML log before it runs the first red rabbit through your poka-yokes, and stops with exit status 2 when it can't. Before, `pym` found that it couldn't write a log only after every red rabbit had run, and stopped with exit status 2 without pulling the andon cord.
- Where standard error isn't a terminal, as in a CI log, the `progress` reporter writes its line every 10 seconds while red rabbits run, even when no red rabbit has finished since the last line. Before, it wrote a line only when a red rabbit finished, so the log had nothing new while a slow poka-yoke ran.

## [0.1.1] - 2026-12-10

### Added

- In [`minitest.test-files`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-config-kdl.md#minitesttest-files) and [`rspec.test-files`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-config-kdl.md#rspectest-files), `pym` leaves out the files that a pattern starting with `!` matches, as it does in `scope`, so with `"test/**/*_test.rb" "!test/fixtures/**/*"`, `pym` leaves out the files under `test/fixtures/`. `pym` refuses such a pattern when it reaches outside the project's root. Before, `pym` read it as a pattern for names that start with `!`, so the files that it was meant to leave out stayed in.

## [0.1.0] - 2026-12-10

### Added

- `pym verify` verifies your [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke), your Minitest or RSpec tests. It makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit), each your code with one known [defect](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#defect), from the Ruby files in your project's `lib/` and `app/` folders, runs each one through your poka-yokes, and reports each one that they [miss](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss).
- `pym` simulates [errors](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#error) in 16 [language constructs](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct): `ArithmeticOperator`, `ArrayDeclaration`, `AssignmentOperator`, `BlockStatement`, `BooleanLiteral`, `CallExpression`, `ConditionalExpression`, `EqualityOperator`, `LogicalOperator`, `MethodExpression`, `ObjectLiteral`, `OptionalChaining`, `RangeOperator`, `Regex`, `StringLiteral`, and `UnaryOperator`.
- Before any red rabbit runs through your poka-yokes, `pym` runs your unchanged code through them, in the [green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#green-rabbit-test), and learns each red rabbit's [controls](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#controls), the poka-yokes that run the code it changes. It runs each red rabbit through its controls alone, and each [static red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#static-red-rabbit) through every poka-yoke that accepted your unchanged code.
- Each red rabbit gets one of seven [statuses](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/statuses-counts-and-miss-rates.md#statuses): `Rejected`, `Timeout`, `FalselyAccepted`, `NoControls`, `Ignored`, `CompileError`, or `RuntimeError`. A red rabbit with `Rejected` or `Timeout` is [detected](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#detected), and one with `FalselyAccepted` or `NoControls` is a miss.
- `pym` reports two [miss rates](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate) for each file and for the whole [verification](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#verification): the miss rate, and the [miss rate based on controlled red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate-based-on-controlled-red-rabbits), which leaves out the red rabbits with no controls. Lower is better. `pym` shows each miss rate in a [zone](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#zone): green, yellow over 20%, and red over 40%, unless you set `zone.yellow` and `zone.red`.
- With `andon` set, `pym verify` exits with status 1 when the whole verification's miss rate is over it: `pym` pulls the [andon](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#andon) cord. It exits with status 2, and says why, when it can't finish the verification, as when a poka-yoke rejects your unchanged code, a [false alarm](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#false-alarm). [Exit statuses of `pym verify`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-command.md#exit-statuses-of-pym-verify) lists them.
- With `reporters`, you choose the [reporters](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/reporters-and-logs.md) that write the [error-proofing verification log](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#error-proofing-verification-log), from five: `clear-text` writes it as text to standard output; `progress` shows on standard error how far the verification has got; `json` writes it to `reports/mutation/mutation.json`, in version 1.0 of the schema that Stryker Mutator's tools use; `html` writes it to `reports/mutation/mutation.html`, a page that you open from disk; and `dashboard` sends it to the Stryker Dashboard, with the API key from the environment variable `STRYKER_DASHBOARD_API_KEY`. Unless you choose, `pym` uses `clear-text`, `progress`, and `html`.
- The `dashboard` reporter takes the project and the version from the environment variables of GitHub Actions, CircleCI, or Travis CI, unless you set `dashboard.project` and `dashboard.version`. With `dashboard.report-type`, you choose whether it sends the whole log or the mutation score alone, which is 100 minus the miss rate.
- With `open-report`, `pym` opens the log in your browser after the green rabbit test, and shows each red rabbit's status on the page as the red rabbit gets it.
- You grant a [deviation permit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#deviation-permit) with a comment in your code that has the names of the language constructs it covers, or `all`, and your reason. A `# pym permit` comment covers the red rabbits from its line to the end of the file, or to a `# pym end permit` comment, and a `# pym permit next-line` comment covers the next line of code. The `permit` option covers every file in [scope](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#scope). `pym` still makes each red rabbit that a permit covers, and lists it as `Ignored` with the reason, without running it through your poka-yokes.
- With `scope`, or `-s`, you choose the files that `pym` makes red rabbits from, as file patterns, and `pym` leaves out the files that a pattern starting with `!` matches. `pym` doesn't make red rabbits from ERB templates: it leaves out, with a warning, those that its default patterns match, and stops with exit status 2 when a pattern that you give matches one.
- `pym` runs red rabbits through your poka-yokes in as many processes at once as you set with `concurrency`, and gives each process a number in the environment variable `PYM_WORKER` that no other process running at the same time has. Unless you set `concurrency`, `pym` uses every processor of a computer with 4 or fewer, and all but one of a computer with more. [How to give each process its own database, port, or files](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/how-to/keep-processes-apart.md) shows how to use `PYM_WORKER`.
- `pym` builds the red rabbits into a copy of your code in a temporary folder, and deletes the folder once it's done with it, so your files stay as they are.
- Each red rabbit's time limit grows with the time that its controls took in the green rabbit test, and you adjust it with `timeout-ms` and `timeout-factor`. The green rabbit test may take 5 minutes, or as many as you set with `green-rabbit-test-timeout-minutes`.
- With `incremental`, `pym` stores each verification's results in `reports/pym-incremental.json`, and in the next verification reuses each result whose files, options, and Ruby haven't changed since. With `force` as well, it runs every red rabbit through your poka-yokes again, and stores the results anew.
- `pym verify` reads its options from `.config/pym/config.kdl`, a KDL file, or from the file that you name with `--config-file`. Each option has a flag of the same name, whose value takes the place of the file's, and without the file every option has its default. [The configuration file](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/pym-config-kdl.md) lists every option.
- `pym init` writes `.config/pym/config.kdl` with the test runner, which it chooses from your project's `test/` or `spec/` folder, and the reporters. At a terminal, it asks for each, unless you give it as a flag or give `--no-input`.
- `pym serve stdio` and `pym serve socket` answer an editor's requests in the Mutation Server Protocol 0.4, for Stryker Mutator's extension for Visual Studio Code, which shows each red rabbit at its line as you write.
- `pym` runs your poka-yokes with your project's Ruby: Ruby 4.0 or 4.1, with Minitest 6, or rspec-core 3.13 or a later 3.x release, in plain Ruby projects and Rails apps. On Ruby 3.3 and 3.4, which Poka-Yoke Mutation doesn't support, `pym` runs and prints a notice at the start of each verification. On a Ruby newer than 4.1, whose syntax `pym` can't parse, it stops with exit status 2.
- On Windows, `pym` stops with exit status 2 at a Minitest class that includes `ActiveSupport::Testing::Isolation`, and names the class. [Test classes that Rails runs in a new process](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/processes.md#test-classes-that-rails-runs-in-a-new-process) has why.
- `pym` comes as a platform gem, on each release's page, for seven platforms: Linux on x86_64 and on ARM64, with glibc 2.28 or later, or with musl, such as Alpine; macOS on Apple silicon; and Windows on x64 and on ARM64. Each gem comes with the Ruby that `pym` runs on, a man page, and completion scripts for Bash, Zsh, Fish, Nushell, and PowerShell.
- `pym` writes in color at a terminal, and without color when you give `--no-color`, when `NO_COLOR` has a value, or when `TERM` is `dumb`. With `log-level`, you set the lowest level of the lines that it writes to standard error.
- When `pym` stops because of a bug in it, it prints a bug report, with what to include when you post it on the forum.

[Unreleased]: https://github.com/setdef/PokaYokeMutation/compare/v0.4.1...HEAD
[0.4.1]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.4.1
[0.4.0]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.4.0
[0.3.0]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.3.0
[0.2.8]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.8
[0.2.7]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.7
[0.2.6]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.6
[0.2.5]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.5
[0.2.4]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.4
[0.2.3]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.3
[0.2.2]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.2
[0.2.1]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.1
[0.2.0]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.2.0
[0.1.6]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.6
[0.1.5]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.5
[0.1.4]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.4
[0.1.3]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.3
[0.1.2]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.2
[0.1.1]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.1
[0.1.0]: https://github.com/setdef/PokaYokeMutation/releases/tag/v0.1.0
