# How to fix a verification that ends with status 2

![Pym, the red rabbit, holds up a lantern and a wrench in a dark room of pipes and gauges, and lights up a broken valve that leaks black smoke.](../images/lantern-and-valve.webp)

This guide shows you how to get from a `pym verify` that ends with [exit status 2](../reference/pym-command.md#exit-statuses-of-pym-verify) to a [verification](../reference/glossary.md#verification) that finishes, or, when the cause is a bug in `pym`, to a bug report on the forum.

Status 2 means that `pym` couldn't finish the verification, so it has no [miss rate](../reference/glossary.md#miss-rate) to give you. It isn't a [miss](../reference/glossary.md#miss), and it isn't a pull of the [andon](../reference/glossary.md#andon) cord, which ends with status 1. For a verification that ends with status 2, `pym` doesn't write a log, so `reports/mutation/` holds nothing from it.

## Read the message

`pym` prints one message on standard error that says why it stopped, and then exits. Find the last lines `pym` printed, and read the whole message: most messages end with what to change. `pym` prints the message at every [`log-level`](../reference/pym-config-kdl.md#log-level), even `off`.

Find the kind of cause in the sections that follow, and do what its section says. Then run `pym verify` again. Once you fix one cause, `pym` may stop for the next.

In CI, the message is in the job's log. Treat status 2 there as a broken job, not as a miss: [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md) has the job's steps.

## A mistake on the command line

`pym` names the flag and what it takes. For a flag that `pym` doesn't take, it names the nearest one that it does:

```text
Unknown flag --zone.yelow. Did you mean --zone.yellow? Run "pym help verify" for the flags.
```

```text
"--andon" on the command line takes a number from 0 to 100, or none, but its value is "fifty".
```

Correct the flag. `pym help verify` lists every flag, and [The `pym` command](../reference/pym-command.md) describes each.

## A mistake in the configuration file

`pym` checks the whole configuration file before it makes any [red rabbit](../reference/glossary.md#red-rabbit), and names the file and the option:

```text
Unknown option "andon-cord" in .config/pym/config.kdl.
```

```text
"scope" in .config/pym/config.kdl has patterns without quotes: lib, *.rb. Write each pattern in quotes, as "lib/**/*.rb": outside quotes, KDL reads /* as the start of a comment.
```

Correct the option, by the rules for each option in [The configuration file](../reference/pym-config-kdl.md), which also lists everything `pym` refuses in the file.

## The project's Ruby and its bundle

When Bundler can't set up your project's bundle, `pym` can't load your [poka-yokes](../reference/glossary.md#poka-yoke), and stops:

```text
pym can't set up the project's bundle, so it can't load the poka-yokes or run red rabbits through them. Setting it up raised:
Bundler::GemNotFound: Could not find minitest-6.1.0, rake-13.4.2, drb-2.2.3, prism-2.1.0 in locally installed gems
Run `bundle install` to install the gems that the Gemfile lists, or correct the Gemfile if Bundler can't read it, then run `pym verify` again.
```

Run `bundle install` in the project, with the Ruby that runs your poka-yokes, and verify again.

The other causes of this kind each have a message that says what to change:

- `pym` refuses a release of Minitest or rspec-core that its test runner doesn't take. Lock a release that it takes in the `Gemfile`; [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md) lists them.
- `PYM_PROJECT_RUBY` and `PYM_PROJECT_RUBY_VERSION` hold the path and the version of the Ruby that runs your poka-yokes. Set both, or neither, and set the path to a Ruby program; [How to install Poka-Yoke Mutation](install-pym.md) says how `pym` chooses the project's Ruby.
- Your poka-yokes run on a Ruby newer than `pym` can read. Run them on Ruby 4.1 or older, or install a later release of `pym`, as the message says; [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md#ruby-newer-than-41) has the message.

## A file in scope

`pym` reads each file in [scope](../reference/glossary.md#scope) before it makes red rabbits from it. It stops for a file that isn't valid Ruby for the project's Ruby:

```text
pym can't parse lib/receipt.rb as Ruby 4.0.10: unexpected 'end', ignoring it, on line 5. Fix the file, or leave it out of scope with a pattern that starts with "!".
```

On Windows, it stops for an ERB template in scope, the default scope included, since it can't make red rabbits from templates there:

```text
pym can't make red rabbits from ERB templates on Windows, and lib/receipts/receipt.text.erb is in scope.
Leave templates out with "!**/*.[eE][rR][bB]" as the last pattern of scope. If your configuration file doesn't set scope, add this line to it:
scope "lib/**/*.rb" "app/**/*.rb" "!**/test/**/*" "!**/spec/**/*" "!**/*_test.rb" "!**/*_spec.rb"
```

It also stops for a file that a pattern matches outside the project's root, a symbolic link that leads to nothing, and a file that you don't have permission to read.

Fix the file, or leave it out of [`scope`](../reference/pym-config-kdl.md#scope) with a pattern that starts with `!`. [How to choose the files `pym` makes red rabbits from](choose-the-files.md) has the patterns.

## Poka-yokes that don't load

When your poka-yokes raise an error as they load, `pym` stops and shows the error. In Acme's shop, with a `require_relative "../lib/invoices"` where `"../lib/invoice"` was meant, the error has the missing file's full path, written here with `/path/to/shop` for the shop's folder:

```text
The project's poka-yokes failed to load, so pym can't run red rabbits through them. Loading them raised:
LoadError: cannot load such file -- /path/to/shop/lib/invoices
```

Run your poka-yokes with your test runner as you usually do, such as `bundle exec rake test`, to see the same error with its backtrace. Fix it, then verify again.

## The green rabbit test

In the [green rabbit test](../reference/glossary.md#green-rabbit-test), `pym` runs your unchanged code through every poka-yoke, once, before any red rabbit. `pym` stops when it can't learn from the test which poka-yokes accept your unchanged code.

### A false alarm

A poka-yoke that rejects your unchanged code is a [false alarm](../reference/glossary.md#false-alarm). `pym` names it and shows its failure:

```text
False alarm in the green rabbit test: the poka-yoke InvoiceTest#test_subtotal_adds_each_line_item rejected your unchanged code, so it can't show whether it rejects a red rabbit. If it shows a defect in your code, fix the code; if not, fix the poka-yoke or leave it out.
Failure:
InvoiceTest#test_subtotal_adds_each_line_item [test/invoice_test.rb:24]:
Expected: 6500
  Actual: 6000
```

Decide which is wrong, the code or the poka-yoke, and fix that one. Where the poka-yoke passes when you run it alone and fails only under `pym`, it may share a database, a port, or a file with poka-yokes that run at the same time: [How to give each process its own database, port, or files](keep-processes-apart.md) covers that case, and [How to verify the poka-yokes of a Rails app](verify-a-rails-app.md) covers a Rails app's database.

### Past its time limit

`pym` stops the green rabbit test after [`green-rabbit-test-timeout-minutes`](../reference/pym-config-kdl.md#green-rabbit-test-timeout-minutes), 5 by default. Here the option was 0.02, and a poka-yoke slept for 3 seconds:

```text
Your poka-yokes took more than 0.02 minutes in the green rabbit test, the limit in green-rabbit-test-timeout-minutes. If your poka-yokes need longer than that to run once, raise the limit, in the configuration file or with --green-rabbit-test-timeout-minutes.
```

If your poka-yokes take that long when you run them yourself, raise the option; [How to set the time limits for red rabbits and the green rabbit test](set-time-limits.md) has how to choose the value. If they don't, a poka-yoke is waiting for something under `pym`, such as a server, a lock, or input: find it and fix it.

### A process that ended

When the process that runs the green rabbit test ends before the test does, `pym` says how it ended and which poka-yoke ran:

```text
The green rabbit test's process exited with status 3, while ReceiptTest#test_prints ran.
```

Look at that poka-yoke, and at the code it runs, for a call that ends the process, such as `exit!`, or that crashes Ruby. If nothing in your code ends the process, report it as a bug.

### A template that `pym` can't reach

`pym` can simulate errors in an ERB template when a poka-yoke renders the template through ERB, Erubi, Herb, Tilt, or ActionView. When a poka-yoke renders a template in scope some other way, or a library renders the text of several templates without saying which file it read, `pym` stops in the green rabbit test, names each template, and says what to do.

### No poka-yoke found

```text
pym didn't find a poka-yoke in the green rabbit test, so it has none to run red rabbits through. The likeliest cause is a pattern in minitest.test-files that doesn't match any file: check the patterns. To accept that, and end the verification with status 0 and without a log, turn on allow-empty, in the configuration file or with --allow-empty.
```

Check [`test-runner`](../reference/pym-config-kdl.md#test-runner) and the patterns in [`minitest.test-files`](../reference/pym-config-kdl.md#minitesttest-files) or [`rspec.test-files`](../reference/pym-config-kdl.md#rspectest-files); [How to choose the poka-yokes `pym` runs](choose-the-poka-yokes.md) has the steps.

Where a project has no poka-yokes yet, as a new project in CI may, set [`allow-empty`](../reference/pym-config-kdl.md#allow-empty) instead. `pym` then ends with status 0, without a log:

```text
pym didn't find a poka-yoke in the green rabbit test. As allow-empty is on, it ends the verification without running red rabbits through poka-yokes or writing a log.
```

## Writing the log

`pym` stops when a reporter can't write its file, and names the reporter, the file, and the reason. Here a file named `reports` stands where `pym` needs a folder:

```text
The html reporter couldn't write reports/mutation/mutation.html, because reports is a file, where a folder has to be. Move that file, or take html out of reporters.
```

Move the file out of the way, or take the reporter out of [`reporters`](../reference/pym-config-kdl.md#reporters). For another reason, such as a folder that you don't have permission to write to, the message gives the system's reason instead. [The files `pym` reads and writes](../reference/files.md) lists each path.

## Warnings that explain a result

For some causes, `pym` finishes the verification and prints a warning rather than stopping: an ERB template whose tags or Ruby don't parse, and a name in a [deviation permit](../reference/glossary.md#deviation-permit) comment that isn't a [language construct](../reference/glossary.md#language-construct)'s. `pym` doesn't make red rabbits from such a template. For a template with the tag `<%= invoice.total( %>`, whose parenthesis isn't closed, `pym` prints:

```text
Warning: pym doesn't make red rabbits from lib/receipts/broken.text.erb, because it can't parse the Ruby in the template's tags as Ruby 4.0.10: unexpected ';'; expected an argument, on line 1.
```

`pym` shows warnings at the `info` and `warn` levels of `log-level`, and hides them at `error`, `fatal`, and `off`. At `trace` and `debug`, `pym` shows nothing more than at `info`. If you lowered `log-level`, set it back to `info` while you look for a cause.

## A bug in `pym`

For any other error, `pym` prints a bug report and exits with status 2. The report starts with `pym stopped because of a bug:`, the error's class, and its message, then lists the backtrace, and ends with the forum's address and what to include.

Report it on the forum, at https://forum.setdef.com/c/pym/16, with:

- the command you ran, with its flags;
- everything `pym` printed, the backtrace included;
- your `.config/pym/config.kdl`, if the project has one;
- the version of `pym`, from `pym --version`;
- your Ruby version, from `ruby -v`, for the Ruby that runs your poka-yokes;
- your operating system and its version.

Leave out anything secret, such as `STRYKER_DASHBOARD_API_KEY`'s value.
