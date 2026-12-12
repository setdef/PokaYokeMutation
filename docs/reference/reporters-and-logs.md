# Reporters and their logs

A reporter is a part of `pym` that writes one form of the [error-proofing verification log](glossary.md#error-proofing-verification-log) of a [verification](glossary.md#verification). You choose the reporters with [`reporters`](pym-config-kdl.md#reporters), whose default is `clear-text`, `progress`, and `html`. Each reporter has an entry, in the order of the names in `reporters`; after them come the live HTML log, the log of the green rabbit test alone, the log level, color, and the bug report. The paths of the files are in [The files `pym` reads and writes](files.md), and what each status means is in [Statuses, counts, and miss rates](statuses-counts-and-miss-rates.md).

The entries describe a full verification. With [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only), `pym` writes [the clear-text log alone, in a shorter form](#the-log-of-the-green-rabbit-test-alone).

In a verification, `pym` writes the clear-text log to standard output, and every other line it prints to standard error. The samples come from `pym verify` on Acme's shop in [`docs/examples/shop/first/`](../examples/shop/first/), whose `lib/invoice.rb` defines `Invoice` and whose poka-yokes are in `test/invoice_test.rb`.

## `clear-text`

**What it writes.** The whole log, as text, to standard output.

**When.** Once, after `pym` has run every [red rabbit](glossary.md#red-rabbit) through your [poka-yokes](glossary.md#poka-yoke). When a verification stops with [status 2](pym-command.md#exit-statuses-of-pym-verify) before then, `pym` doesn't write the clear-text log.

**Sample.** The standard output of `pym verify` on Acme's shop, with the default options:

```text

All poka-yokes/invoice_test.rb
  ✓ test_no_discount_below_the_threshold (rejected 14)
  ✓ test_subtotal_adds_each_price_times_its_quantity (rejected 1)
  ✓ test_ten_percent_off_from_the_threshold (rejected 7)

[NoControls] BlockStatement
lib/invoice.rb:41:5
-       today > @due_on
+       nil

[NoControls] ConditionalExpression
lib/invoice.rb:41:5
-       today > @due_on
+       true

[NoControls] ConditionalExpression
lib/invoice.rb:41:5
-       today > @due_on
+       false

[FalselyAccepted] EqualityOperator
lib/invoice.rb:31:6
-       (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
+       (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
Controls:
    test_no_discount_below_the_threshold
    test_ten_percent_off_from_the_threshold


[NoControls] EqualityOperator
lib/invoice.rb:41:5
-       today > @due_on
+       today >= @due_on

[NoControls] EqualityOperator
lib/invoice.rb:41:5
-       today > @due_on
+       today <= @due_on

Ran 1.04 poka-yokes per red rabbit on average.
------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
            |        % Miss rate |            |           |                    |               |                |                |
File        | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files   | 21.43 |       4.35 |         22 |         0 |                  1 |             5 |              0 |              0 |
 invoice.rb | 21.43 |       4.35 |         22 |         0 |                  1 |             5 |              0 |              0 |
------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 21.43%, in the yellow zone.
```

**What each part means.** The log has five parts, in this order.

1. **The poka-yokes,** as a tree of their files under `All poka-yokes`. A folder or file with one child shares a line with that child, as in `All poka-yokes/invoice_test.rb`. Each poka-yoke has its name and one of three marks:
   - `✓` and `(rejected N)`: the poka-yoke rejected N red rabbits.
   - `~` and `(control of N)`: the poka-yoke rejected none, and is one of the [controls](glossary.md#controls) of N red rabbits.
   - `✘` and `(control of 0)`: the poka-yoke rejected none, and is a control of none.
2. **Each miss,** a red rabbit [falsely accepted](glossary.md#falselyaccepted) or with [no controls](glossary.md#nocontrols), file by file:
   - `[Status] LanguageConstruct`: the red rabbit's status and its [language construct](glossary.md#language-construct)'s name.
   - `path:line:column`: where the change starts.
   - The lines that start with `-`: your code as it is. The line that starts with `+`: the same code with the red rabbit's change.
   - `Controls:`, for a red rabbit falsely accepted: the first three of its controls, then `and 1 more poka-yoke` or `and N more poka-yokes` when it has more. For a [static red rabbit](glossary.md#static-red-rabbit) falsely accepted, the line is `Ran this red rabbit through every poka-yoke.` instead.
3. **The average:** the number of poka-yokes that ran to a result, over the number of red rabbits, `Ignored` ones included, to two decimal places. When the verification has no red rabbits at all, the line is `Ran 0 red rabbits through your poka-yokes.`
4. **The table:** a row for all files, then a row for each folder and file, indented under its folder. Its columns are the [miss rate](glossary.md#miss-rate) (`total`), the [miss rate based on controlled red rabbits](glossary.md#miss-rate-based-on-controlled-red-rabbits) (`controlled`), and the count of red rabbits with each status. A miss rate that has no value is `n/a`. The table has no column for red rabbits with the status `Ignored`.
5. **The miss rate line:** the whole verification's miss rate and its [zone](glossary.md#zone), as `Miss rate 21.43%, in the yellow zone.` When no red rabbit was detected or missed, the line is `Miss rate n/a: 0 red rabbits detected or missed.`

When `pym` pulls the [andon](glossary.md#andon) cord, it writes `Andon cord pulled: ...` to standard error after the log. [Statuses, counts, and miss rates](statuses-counts-and-miss-rates.md) has the rule.

## `progress`

**What it writes.** How far the verification has got, to standard error, while `pym` runs red rabbits through your poka-yokes.

**When.** From the end of the [green rabbit test](glossary.md#green-rabbit-test) to the end of the verification. Where standard error is a terminal, `pym` redraws one line in place after each red rabbit, and ends it with a new line. Elsewhere, such as in CI, it writes a new line every 10 seconds, even when no red rabbit has finished since the last one, so a log shows that the verification is still working. In a verification that takes less than 10 seconds, `pym` doesn't write a progress line.

**Sample.** The line's times and counts change from moment to moment and from run to run, so its parts are described here instead of shown.

**What each part means.**

- `Verifying`, then, on a terminal only, a bar of `=` characters, up to 50 wide, that fills as the percent rises.
- The percent of the work done. `pym` weighs each red rabbit by how long its controls took in the green rabbit test, so a red rabbit whose controls took 200 ms there counts twice as much toward the percent as one whose controls took 100 ms.
- `elapsed:` and `remaining:`, each rounded: `<1m` under a minute, then `~Nm`, then `~Nh Nm`. `remaining` is `n/a` until the first red rabbit has a result, and again when less than a second is left.
- `N/M red rabbits run through your poka-yokes`.
- The count of red rabbits falsely accepted, and the count with the status `Timeout`.

## `json`

**What it writes.** The whole log, as JSON on one line, to `reports/mutation/mutation.json` under the project's root, in version `1.0` of the schema that Stryker's tools share for their logs. Its fields, and three of its status values, are in that schema's words.

**When.** Once, after `pym` has run every red rabbit through your poka-yokes, replacing the file from an earlier verification. Before any red rabbit runs, `pym` ends the verification with status 2 when the file's path leads outside the project's root through a symbolic link, or when a poka-yoke's file has a name that isn't valid UTF-8, which JSON can't hold.

**Sample.** An excerpt of the file from the run of Acme's shop, indented here, with each file's `source`, each red rabbit's `duration`, and most red rabbits and poka-yokes left out:

```json
{
  "schemaVersion": "1.0",
  "thresholds": {
    "high": 80,
    "low": 60
  },
  "framework": {
    "name": "Poka-Yoke Mutation",
    "version": "0.1.2"
  },
  "files": {
    "lib/invoice.rb": {
      "language": "ruby",
      "mutants": [
        {
          "id": "1",
          "mutatorName": "ArithmeticOperator",
          "replacement": "price / quantity",
          "location": {
            "start": { "line": 26, "column": 36 },
            "end": { "line": 26, "column": 52 }
          },
          "status": "Killed",
          "statusReason": "Failure:\nInvoiceTest#test_subtotal_adds_each_price_times_its_quantity [test/invoice_test.rb:19]:\nExpected: 6000\n  Actual: 2250\n",
          "coveredBy": [
            "InvoiceTest#test_no_discount_below_the_threshold",
            "InvoiceTest#test_subtotal_adds_each_price_times_its_quantity",
            "InvoiceTest#test_ten_percent_off_from_the_threshold"
          ],
          "killedBy": [
            "InvoiceTest#test_subtotal_adds_each_price_times_its_quantity"
          ],
          "testsCompleted": 2,
          "static": false
        },
        {
          "id": "15",
          "mutatorName": "BlockStatement",
          "replacement": "nil",
          "location": {
            "start": { "line": 41, "column": 5 },
            "end": { "line": 41, "column": 20 }
          },
          "status": "NoCoverage",
          "static": false
        }
      ]
    }
  },
  "testFiles": {
    "test/invoice_test.rb": {
      "tests": [
        {
          "id": "InvoiceTest#test_no_discount_below_the_threshold",
          "name": "test_no_discount_below_the_threshold"
        }
      ]
    }
  }
}
```

**What each part means.**

- `thresholds`: `high` is 100 minus [`zone.yellow`](pym-config-kdl.md#zoneyellow), and `low` is 100 minus [`zone.red`](pym-config-kdl.md#zonered), because the schema's thresholds are mutation scores, and a mutation score is 100 minus the miss rate.
- `files`: each file in scope that has red rabbits, by its path from the project's root, with its whole text in `source`.
- `mutants`: one entry for each red rabbit.
  - `id`: the red rabbit's number in this verification.
  - `mutatorName`: its language construct's name.
  - `replacement`: the code that the red rabbit's change puts between `location`'s `start` and `end`. Lines and columns count from 1.
  - `description`: for a red rabbit whose language construct is `Regex`, what its change does to the pattern.
  - `status`: the red rabbit's status, with three in the schema's words: `Killed` for `Rejected`, `Survived` for `FalselyAccepted`, and `NoCoverage` for `NoControls`. `Timeout`, `Ignored`, `CompileError`, and `RuntimeError` have the same names in both.
  - `statusReason`: why the red rabbit has its status: the failure message of the poka-yoke that rejected it, the time limit it ran past, how the process that ran it ended with `RuntimeError`, or the reason it is `Ignored`. A result reused from an earlier verification starts with `Reused from the verification of` and that verification's time.
  - `coveredBy`: the red rabbit's controls. `killedBy`: the poka-yoke that rejected it.
  - `testsCompleted`: how many poka-yokes ran to a result. `duration`: the milliseconds that running the red rabbit through them took.
  - `static`: whether it is a static red rabbit.
  - `pym` leaves out a field without a value, as it leaves out `killedBy` for a red rabbit that no poka-yoke rejected.
- `testFiles`: each poka-yoke file, by its path, with its whole text in `source`, and each poka-yoke in `tests`, by the `id` that `coveredBy` and `killedBy` use. The poka-yokes whose file `pym` can't read inside the project are listed under the name `""`.

## `html`

**What it writes.** The whole log, as one HTML page, to `reports/mutation/mutation.html` under the project's root. The page holds the same log as the `json` reporter's file, and the script that shows it, so you can open it from disk in a browser, without a server or a network. You need a browser that supports custom elements, such as a current Chrome, Firefox, or Safari.

**When.** Once, after `pym` has run every red rabbit through your poka-yokes, replacing the file from an earlier verification. Before any red rabbit runs, `pym` ends the verification with status 2 for a symbolic link or a poka-yoke file's name, as it does for `json`.

**What each part means.** On the page, you see each file in scope with its red rabbits marked in its code, and each red rabbit's change and status. The page's words are the schema's, as in the `json` reporter's file: `Killed`, `Survived`, and `NoCoverage` for three statuses, and a mutation score, which is 100 minus the miss rate, where the clear-text log shows the miss rate.

## The live HTML log

**What it writes.** The same page as the `html` reporter's, opened in a browser while the verification goes on. It isn't one of `reporters`: you turn it on with [`open-report`](pym-config-kdl.md#open-report), alongside any reporters.

**When.** After the green rabbit test, `pym` writes the page to a temporary folder, starts a server for it on `127.0.0.1`, at a port the system chooses, and opens the page in your default browser: with `open` on macOS, Explorer on Windows, and `xdg-open` elsewhere. At first, the page lists each red rabbit that `pym` will run through your poka-yokes with the status [`Pending`](glossary.md#pending), and every other red rabbit with its status. `pym` sends each red rabbit's status to the page as the red rabbit gets it. When the verification ends, `pym` stops the server and deletes the folder, and your browser goes on showing the page as it was at the end.

**Sample.** The address and the folder change with every run, so the lines are described here instead of shown. `pym` writes to standard error:

- `Opening the live HTML log in a browser, ...`, with the server's address, and the path of the page to open yourself if no browser opens.
- `pym didn't open a browser: ...`, with the reason and the path, when the browser's command can't run.
- `pym can't open the live HTML log in a browser, because ...`, when the server doesn't start, or when a file's name isn't valid UTF-8. The verification goes on without the live log.
- `pym ended the live log's server, because ...`, when the server can't keep up. The verification goes on without the live log.

[How to watch a verification as it runs](../how-to/watch-a-verification-live.md) says when it helps.

## `dashboard`

**What it writes.** The log, sent to the Stryker Dashboard, or to the dashboard at [`dashboard.base-url`](pym-config-kdl.md#dashboardbase-url), whose default is `https://dashboard.stryker-mutator.io`. [How to send the log to the Stryker Dashboard](../how-to/send-the-log-to-the-dashboard.md) has the steps.

**When.** Once, after `pym` has run every red rabbit through your poka-yokes. The request is:

- `PUT`, to the dashboard's address, then `/api/reports/`, the project, `/`, and the version, then `?module=` and the module when [`dashboard.module`](pym-config-kdl.md#dashboardmodule) has one.
- With the API key from the environment variable `STRYKER_DASHBOARD_API_KEY` in the header `X-Api-Key`, `Content-Type: application/json`, and `User-Agent: pym/` and the version of `pym`.
- With the body you choose with [`dashboard.report-type`](pym-config-kdl.md#dashboardreport-type): `full`, the same log as the `json` reporter's file, or `mutationScore`, a JSON object whose `mutationScore` is 100 minus the miss rate.
- With a time limit of 180 seconds.

The project and the version are [`dashboard.project`](pym-config-kdl.md#dashboardproject) and [`dashboard.version`](pym-config-kdl.md#dashboardversion). Where either has no value, `pym` takes it from the CI service it runs in:

| CI service | `pym` finds it by | Project | Version |
| - | - | - | - |
| Travis CI | `HAS_JOSH_K_SEAL_OF_APPROVAL` | `github.com/` and `TRAVIS_REPO_SLUG` | `TRAVIS_PULL_REQUEST_BRANCH`, or `TRAVIS_BRANCH` |
| CircleCI | `CIRCLECI` | The host of `CIRCLE_REPOSITORY_URL`, `CIRCLE_PROJECT_USERNAME`, and `CIRCLE_PROJECT_REPONAME`, joined by `/` | `CIRCLE_PR_NUMBER`, `CIRCLE_BRANCH`, or `CIRCLE_TAG` |
| GitHub Actions | `GITHUB_ACTION` | `github.com/` and `GITHUB_REPOSITORY` | From `GITHUB_REF`: `PR-` and the number for a pull request, or the branch or tag |

With `full`, `pym` refuses a poka-yoke file's name that isn't valid UTF-8 before any red rabbit runs, as it does for `json`.

**Sample.** The line that `pym verify --reporters dashboard` adds to standard error on Acme's shop, outside CI, with no project or version:

```text
pym didn't send the log to the dashboard: dashboard.project, dashboard.version, or both have no value, and pym isn't running in Travis CI, CircleCI, or GitHub Actions, which give them.
```

**What each part means.** `pym` writes one or two of these lines:

- `Sending the log to the dashboard: PUT ...`: the address, the size of the body in bytes, and the time limit, before the request.
- `Log available at: ...`: the address of the log on the dashboard, from the dashboard's answer.
- `pym didn't send the log to the dashboard: ...`: the project or the version has no value.
- `Could not upload the log to the dashboard. ...`: the request failed, or `pym` didn't make it, with the reason, such as a missing API key, a `401 Unauthorized` answer, or the time limit. `pym verify` ends with the same exit status whether or not the upload succeeds.

`pym` never prints the API key.

## The log of the green rabbit test alone

**What it writes.** With [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only), `pym` ends the verification after the green rabbit test, and the `clear-text` reporter writes what the test found to standard output. `pym` doesn't write the JSON log or the HTML log, send a log to the dashboard, open the live HTML log, or show progress, so the logs of an earlier full verification stay as they were.

**When.** Once, after the green rabbit test.

**Sample.** The standard output of `pym verify --green-rabbit-test-only` on the shop in [`docs/examples/shop/first/`](../examples/shop/first/), with one entry of its five red rabbits with no controls, and the other four left out:

```text

All poka-yokes/invoice_test.rb
  ~ test_no_discount_below_the_threshold (control of 17)
  ~ test_subtotal_adds_each_price_times_its_quantity (control of 8)
  ~ test_ten_percent_off_from_the_threshold (control of 19)

[NoControls] BlockStatement
lib/invoice.rb:41:5
-       today > @due_on
+       nil

------------|-------------|---------------|-----------|----------------|
            | % Miss rate |               |           |                |
File        |    at least | # no controls | # Pending | # CompileError |
------------|-------------|---------------|-----------|----------------|
All files   |       17.86 |             5 |        23 |              0 |
 invoice.rb |       17.86 |             5 |        23 |              0 |
------------|-------------|---------------|-----------|----------------|
Miss rate at least 17.86%: 5 red rabbits have no controls, and 23 haven't run through your poka-yokes.
```

**What each part means.** The log has four parts, in this order.

1. **The poka-yokes,** as in the [`clear-text`](#clear-text) log. Each is marked `~`, with the count of red rabbits that it is one of the controls of, or `✘`, when it is a control of none.
2. **Each red rabbit with no controls,** as in the `clear-text` log.
3. **The table:** for all files and for each folder and file, the [minimum miss rate](statuses-counts-and-miss-rates.md#minimum-miss-rate) (`at least`), and the counts of red rabbits with no controls, of those that haven't run through your poka-yokes (`# Pending`), and of those with `CompileError`.
4. **The miss rate line:** the whole verification's minimum miss rate and the two counts it comes from. It has no zone and no color.

When `reporters` lists `json`, `html`, or `dashboard`, `pym` says on standard error which log it didn't write:

```text
As green-rabbit-test-only is on, pym didn't write the log of the html reporter.
```

## Log level

With [`log-level`](pym-config-kdl.md#log-level), you set the lowest level of the lines that `pym` writes to standard error: `trace`, `debug`, `info`, `warn`, `error`, `fatal`, or `off`, from lowest to highest. Its default is `info`. `pym` writes a line when its level is at or above `log-level`.

`pym` writes lines at two levels:

| Level | Lines |
| - | - |
| `warn` | ERB templates left out of the default scope; a name in a [permit comment](deviation-permit-comments.md) that isn't a language construct's; a temporary folder that `pym` couldn't delete |
| `info` | The green rabbit test's line; ending without poka-yokes under [`allow-empty`](pym-config-kdl.md#allow-empty); the logs not written under [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only); the dashboard's `Log available at` and `didn't send` lines |

So `debug` and `trace` show the same lines as `info`. Whatever `log-level` is, `pym` writes its other lines to standard error, such as the errors that end a verification, the andon line, the live HTML log's lines, the dashboard's other lines, the lines about stored results, and the bug report.

## Color

`pym` writes in color to standard output when standard output is a terminal, and to standard error when standard error is a terminal. It writes without color when you give `--no-color`, when the environment variable `NO_COLOR` has a value, or when `TERM` is `dumb`.

- The miss rates in the table and the miss rate line are green, yellow, or red by their zone, and a miss rate of `n/a` is gray.
- In each miss, the path is cyan, the line and column are yellow, the `-` lines are red, and the `+` line is green.
- In the tree of poka-yokes, `✓` is green, `~` is blue, and `✘` is red.
- In the progress line, the bar is green, a count of red rabbits falsely accepted above 0 is red, and a count with `Timeout` above 0 is yellow.

## The bug report

When `pym` stops because of a bug in `pym`, it writes a bug report to standard error and exits with status 2. The report has:

- `pym stopped because of a bug:`, the error's class, and its message.
- The backtrace.
- `Report it on the forum at https://forum.setdef.com/c/pym/16`, and a list of what to include: the command you ran, what it printed, your Ruby version, your operating system, and the backtrace.

When `pym` can't write the whole report, it writes `pym stopped because of a bug:` and the error's class alone. [How to fix a verification that ends with status 2](../how-to/fix-a-verification-that-cant-finish.md) says what to put in a bug report.
