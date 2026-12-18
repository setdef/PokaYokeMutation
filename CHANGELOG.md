# Changelog

Each release of **Poka-Yoke Mutation** has a section in this file, which lists what changed in that release for the people who use `pym`. The Unreleased section lists what is on `trunk` and in no release yet. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- `pym` runs each [red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) through its [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke) once, and a [`Timeout`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/statuses-counts-and-miss-rates.md#timeout) from that run is final. Before, `pym` ran each red rabbit with `Timeout` through its poka-yokes a second time, with its time limit widened by how much the processes running at once slowed one another, and the second run gave the red rabbit its status. With a high `concurrency`, a red rabbit that its poka-yokes would falsely accept if they ran alone can get `Timeout`, which counts as [detected](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#detected), so the [miss rate](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate) can come out lower. [How to set the time limits for red rabbits and the green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/how-to/set-time-limits.md#if-red-rabbits-get-timeout-on-a-slow-machine) has what to do.

## [0.2.2] - 2026-12-17

### Added

- `ignore-static`, with the flags `--ignore-static` and `--no-ignore-static`, gives the status [`Ignored`](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#ignored) to each [static red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#static-red-rabbit), a red rabbit in code that runs once, when its file loads, and doesn't run it through your poka-yokes. Without it, `pym` runs each one through every poka-yoke that accepted your unchanged code, each in a fresh process that loads the project again. A red rabbit whose code also runs while a poka-yoke runs still runs through its [controls](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#controls). An `Ignored` red rabbit counts toward no miss rate. The option is `false` by default.

### Fixed

- On Linux and macOS, a process that your poka-yokes start in a process group of its own with `pgroup: true` to `Process.spawn`, `Kernel#spawn`, or `IO.popen`, as selenium-webdriver starts chromedriver and Chrome for a Rails system test, ends with the process that runs its red rabbit's poka-yokes. Before, it ran until you ended it.
- On Windows, a process that your poka-yokes start, such as a browser for a Rails system test, ends with the process that runs its red rabbit's poka-yokes. Before, it ran until `pym` ended.

## [0.2.1] - 2026-12-17

### Fixed

- A poka-yoke that starts `ruby` or `bundle` by name runs the Ruby that your project's own test command runs, where it ran the Ruby that ships inside `pym`. Each process that runs your poka-yokes starts with the `PATH` that you started `pym` with.

## [0.2.0] - 2026-12-14

### Removed

- A release has no gem for Linux with musl, such as Alpine: `x86_64-linux-musl` and `aarch64-linux-musl`. A release has a gem for each of five platforms: `x86_64-linux`, `aarch64-linux`, `arm64-darwin`, `x64-mingw-ucrt`, and `aarch64-mingw-ucrt`.

## [0.1.6] - 2026-12-12

### Fixed

- On Windows, `bundle exec pym` starts in a project whose bundle doesn't lock `fiddle`, such as one whose Gemfile lists only `pym`. Before, every `pym` command there stopped with `cannot load such file -- fiddle/import (LoadError)`.

## [0.1.5] - 2026-12-12

### Added

- `pym` makes red rabbits from patterns and flip-flops. In the `ConditionalExpression` [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct), `paid = (order.status in :paid | :shipped)` becomes `paid = (true)` and `paid = (false)`, and each alternative of `:paid | :shipped` is dropped in turn, in a pattern match or in a `case`/`in`. In the `RangeOperator` language construct, a flip-flop such as `show(invoice) if (invoice.id == first_id)..(invoice.id == last_id)` gets `...` for `..`, and the other way round.
- `pym` makes red rabbits from `nil`, in a 19th [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct), `NullLiteral`. In each, `nil` becomes `"pym was here!"`, the string that `StringLiteral` fills an empty string with: `@coupon = nil` becomes `@coupon = "pym was here!"`, and `pay(invoice, coupon: nil)` becomes `pay(invoice, coupon: "pym was here!")`. A miss shows that no poka-yoke sends a value other than `nil` there, or that none checks what the code does with one. You name it in a [deviation permit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#deviation-permit) comment or in `permit` as you name the other language constructs.

### Changed

- The `SymbolLiteral` red rabbit of a symbol that holds the name of an instance variable, a class variable, a global variable, or a constant keeps that kind of name, as a mistake in it would: `instance_variable_get(:@total)` becomes `instance_variable_get(:@pym_was_here)`, and `:Total` becomes `:PymWasHere`. Before, each became `:pym_was_here`, which Ruby rejects with a `NameError` where it accepts a mistaken name of the same kind, so such a red rabbit was easier for your poka-yokes to reject than the mistake it simulates.

## [0.1.4] - 2026-12-12

### Added

- `pym` makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from symbols, in an 18th [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct), `SymbolLiteral`. In each, a symbol becomes `:pym_was_here`, spelled to fit where it stands: `self.status = :paid` becomes `self.status = :pym_was_here`, `notify(customer, via: :email)` becomes `notify(customer, pym_was_here: :email)`, and `%i[paid void]` becomes `%i[pym_was_here void]`. A call that is a whole statement, such as `before_save :normalize_email`, still gets its `CallExpression` red rabbit beside them. `pym` leaves alone a name that Ruby needs defined as the file loads, such as the argument of `private_constant`. You name it in a [deviation permit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#deviation-permit) comment or in `permit` as you name the other language constructs.
- `pym` makes red rabbits from a string written as a hash key with `=>`: `rates = { "SAVE10" => 0.1 }` becomes `rates = { "" => 0.1 }`, in the `StringLiteral` [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct). A key written with a colon is a symbol, which `SymbolLiteral` covers.
- `pym` removes a `yield` and a bare `super` that stands as a statement, in the `CallExpression` [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct): a `yield` in `each_item`, or the `super` in an `initialize`, becomes `nil`. A `super` with an argument list, and a `yield` or `super` whose value is used, keep no red rabbit.

## [0.1.3] - 2026-12-12

### Added

- `pym` makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from number literals, in a 17th [language construct](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct), `NumberLiteral`. In each, an integer, float, rational, or imaginary number other than zero becomes a zero of the same kind, and a zero becomes a one: `retries = 3` becomes `retries = 0`, `line_items[0]` becomes `line_items[1]`, and `rate = 0.1` becomes `rate = 0.0`. You name it in a [deviation permit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#deviation-permit) comment or in `permit` as you name the other language constructs.

### Fixed

- Your RSpec poka-yokes can use what the `rspec` command loads with its formatters without requiring it, such as `StringIO`, which RSpec's default formatter loads. Before, a poka-yoke that used `StringIO` passed under the `rspec` command and rejected your unchanged code under `pym`, a [false alarm](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#false-alarm), and the verification ended with exit status 2. When you give `--format` a formatter that RSpec can't find, `pym` stops as it does for a spec file that raises while it loads, as the `rspec` command stops.

## [0.1.2] - 2026-12-11

### Added

- `green-rabbit-test-only`, with the flags `--green-rabbit-test-only` and `--no-green-rabbit-test-only`, ends a verification after the [green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#green-rabbit-test), without running a red rabbit through your poka-yokes. `pym` then lists each red rabbit with [no controls](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#nocontrols), gives the lowest miss rate that a full verification can come to, as in `Miss rate at least 17.24%`, and pulls the andon cord when that minimum is over `andon`. It leaves the JSON and HTML logs, the Stryker Dashboard, and the stored results of `incremental` as they were.

### Fixed

- `pym` checks that it can write each log, the JSON log and the HTML log, before it runs the first red rabbit through your poka-yokes, as it already does for the file of stored results. Before, a folder it couldn't write in stopped it with exit status 2 only after every red rabbit had run, before it could pull the andon cord.
- Where standard error isn't a terminal, the `progress` reporter writes its line every 10 seconds while red rabbits run through your poka-yokes, even when no red rabbit has finished since the last line. Before, it wrote only as a red rabbit finished, so a log showed nothing while one poka-yoke ran for a long time.

## [0.1.1] - 2026-12-10

### Added

- `minitest.test-files` and `rspec.test-files` leave out the files that a pattern starting with `!` selects, as `scope` does, so that a project can leave out the files under a folder such as `test/fixtures/` that `test/**/*_test.rb` selects. `pym` refuses a pattern starting with `!` that reaches outside the project's root.

## [0.1.0] - 2026-12-10

### Added

- `pym verify` verifies your [poka-yokes](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#poka-yoke), your Minitest or RSpec tests. It makes [red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#red-rabbit) from the Ruby files in your project's `lib/` and `app/` folders, or the files you choose, each your code with one known [defect](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#defect), runs each red rabbit through your poka-yokes, and reports each one that they [missed](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss).
- `pym` simulates [errors](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#error) in 16 [language constructs](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#language-construct): `ArithmeticOperator`, `ArrayDeclaration`, `AssignmentOperator`, `BlockStatement`, `BooleanLiteral`, `CallExpression`, `ConditionalExpression`, `EqualityOperator`, `LogicalOperator`, `MethodExpression`, `ObjectLiteral`, `OptionalChaining`, `RangeOperator`, `Regex`, `StringLiteral`, and `UnaryOperator`. Each red rabbit's change lands in one of them, at one place in your code.
- Before any red rabbit runs through your poka-yokes, `pym` runs your unchanged code through them, in the [green rabbit test](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#green-rabbit-test). There it learns which poka-yokes run the code that each red rabbit changes, its [controls](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#controls), and it runs each red rabbit through its controls alone. A [static red rabbit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#static-red-rabbit), whose change is in code that runs as its file loads, runs through every poka-yoke that accepted your unchanged code.
- Each red rabbit gets one status: `Rejected` when a poka-yoke failed with it in your code; `Timeout` when its poka-yokes ran past its time limit before any failed; `FalselyAccepted` when its poka-yokes ran to a result and none failed; `NoControls` when no poka-yoke runs the code it changes; `Ignored` under a [deviation permit](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#deviation-permit), or when `pym` can't build it into your code; `CompileError` when its code doesn't parse as Ruby; and `RuntimeError` when its poka-yokes didn't each end in a result. A red rabbit falsely accepted is a miss, and so is one with no controls.
- `pym` reports two [miss rates](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate) for each file and for the whole [verification](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#verification): the share of the red rabbits that your poka-yokes could have missed and did, and the [miss rate based on controlled red rabbits](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#miss-rate-based-on-controlled-red-rabbits), which leaves out the red rabbits with no controls. Lower is better. `pym` shows each miss rate in a [zone](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#zone), green, yellow, or red. The yellow zone starts over a miss rate of 20%, and the red zone over 40%, unless you set `zone.yellow` and `zone.red`.
- With `andon` set, `pym verify` exits with status 1 when the whole verification's miss rate is over it: `pym` pulls the [andon](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#andon) cord, so that your CI build can fail. It exits with status 2, and says why, when it can't finish the verification, as when a poka-yoke rejects your unchanged code, a [false alarm](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#false-alarm).
- You choose the reporters that write the [error-proofing verification log](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#error-proofing-verification-log) with `reporters`, from five: `clear-text` writes it as text to standard output; `progress` shows how far the verification has got on standard error; `json` writes it to `reports/mutation/mutation.json`, in version 1.0 of the schema that Stryker Mutator's tools share; `html` writes it to `reports/mutation/mutation.html`, a page that you open from disk with no server; and `dashboard` sends it to the Stryker Dashboard, with the API key in the environment variable `STRYKER_DASHBOARD_API_KEY`. Unless you choose, `pym` uses `clear-text`, `progress`, and `html`.
- The `dashboard` reporter takes the project and the version from the environment variables of GitHub Actions, CircleCI, or Travis CI where you don't set them with `dashboard.project` and `dashboard.version`. With `dashboard.report-type`, you choose whether it sends the whole log or the mutation score alone, which is 100 minus the miss rate.
- With `open-report`, `pym` opens the log in your browser after the green rabbit test, and shows each red rabbit's status on the page as the red rabbit gets it.
- You grant a deviation permit with a comment in your code, with the names of the language constructs it covers, or `all`, and your reason. A `# pym permit` comment covers the red rabbits from its line to the end of the file, or to a `# pym end permit` comment, and a `# pym permit next-line` comment covers the next line of code. The `permit` option covers every file in [scope](https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/glossary.md#scope). `pym` still makes each red rabbit that a permit covers, lists it as `Ignored` with the reason, and doesn't run it through your poka-yokes.
- With `scope`, or `-s`, you choose the files that `pym` makes red rabbits from, as file patterns, and `pym` leaves out the files that a pattern starting with `!` matches. `pym` doesn't make red rabbits from ERB templates: it leaves out, with a warning, those that its default patterns match, and stops with status 2 when a pattern that you give matches one.
- `pym` runs red rabbits through your poka-yokes in as many processes at once as you set with `concurrency`, and gives each process a different number in the environment variable `PYM_WORKER`, so that poka-yokes that share a database, a port, or files can use one each. Unless you set `concurrency`, `pym` uses every processor of a computer with 4 or fewer, and all but one of a computer with more.
- `pym` leaves your files as they are: it builds the red rabbits into a copy of your code in a temporary folder, and deletes the folder once it's done with it.
- Each red rabbit's time limit grows with the time that its controls took in the green rabbit test, and you adjust it with `timeout-ms` and `timeout-factor`. The green rabbit test may take 5 minutes, or as many as you set with `green-rabbit-test-timeout-minutes`.
- With `incremental`, `pym` stores each verification's results in `reports/pym-incremental.json`, and in the next verification reuses each result whose files, options, and Ruby haven't changed since, so it runs fewer red rabbits through your poka-yokes. With `force` as well, it runs every red rabbit through them again, and stores the results anew.
- `pym verify` reads its options from `.config/pym/config.kdl`, a KDL file, or from the file that you name with `--config-file`. Each option has a flag of the same name, whose value takes the place of the file's, and without the file every option has its default. `pym help verify` lists every flag.
- `pym init` writes `.config/pym/config.kdl` with the test runner, which it chooses from your project's `test/` or `spec/` folder, and the reporters. At a terminal it asks for each, unless you give it as a flag or give `--no-input`.
- `pym serve stdio` and `pym serve socket` answer an editor's requests in the Mutation Server Protocol 0.4, so that Stryker Mutator's extension for Visual Studio Code shows each red rabbit at its line as you write.
- `pym` runs your poka-yokes with your project's Ruby: Ruby 4.0 or 4.1, with Minitest 6, or rspec-core 3.13 or a later 3.x release, in plain Ruby projects and Rails apps. On Ruby 3.3 and 3.4, which Poka-Yoke Mutation doesn't support, `pym` runs and prints a notice at the start of each verification. On a Ruby newer than 4.1, whose syntax `pym` can't parse, it stops with status 2.
- On Windows, where Ruby has no `fork`, `pym` refuses a Minitest class that includes `ActiveSupport::Testing::Isolation`, because Rails would run its poka-yokes in a process that loads your unchanged code.
- `pym` comes as a platform gem, from the release's page, for each of seven platforms: Linux on x86_64 and on ARM64, with glibc 2.28 or later, or with musl, such as Alpine; macOS on Apple silicon; and Windows on x64 and on ARM64. Each gem holds the Ruby that `pym` runs on, a man page, and completion scripts for Bash, Zsh, Fish, Nushell, and PowerShell.
- `pym` writes in color at a terminal, and without color when you give `--no-color`, when `NO_COLOR` has a value, or when `TERM` is `dumb`. With `log-level`, you set the lowest level of the lines that it writes to standard error.
- When `pym` stops because of a bug in it, it prints a bug report, with what to include when you post it on the forum.

[Unreleased]: https://github.com/setdef/PokaYokeMutation/compare/v0.2.2...HEAD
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
