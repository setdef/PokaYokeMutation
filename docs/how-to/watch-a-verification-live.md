# How to watch a verification as it runs

![Pym, the red rabbit, leans forward on a stool to watch a board of lamps. The lamps on the left are lit, most green and two red, one in the middle flashes on, and those on the right are still dark.](../images/lamp-board.webp)

This guide shows you how to have `pym` open the live HTML log in your browser, so that you see each [red rabbit](../reference/glossary.md#red-rabbit)'s status as it gets one, while a long [verification](../reference/glossary.md#verification) goes on. It starts from a verification long enough that you want to read results before it ends, and ends with the log open in a browser and filled in until `pym` finishes.

The live HTML log is the page that the `html` reporter writes, with each result added as `pym` has it; [The live HTML log](../reference/reporters-and-logs.md#the-live-html-log) describes it. It doesn't take the place of `reports/mutation/mutation.html`, which the `html` reporter writes when the verification ends.

## Turn on the live log

For one verification, give the flag [`--open-report`](../reference/pym-command.md#flags-of-pym-verify):

```sh
pym verify --open-report
```

To have it for every verification of the project, set [`open-report`](../reference/pym-config-kdl.md#open-report) in `.config/pym/config.kdl`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
open-report #true
```
<!-- SPDX-SnippetEnd -->

If the file is committed and `pym` reads it in your CI build too, give the flag rather than setting the option, or turn it off in the CI job with `--no-open-report`: a CI job has nobody to watch the page.

## Read the log while `pym` works

1. Start the verification. `pym` runs the [green rabbit test](../reference/glossary.md#green-rabbit-test) first, and opens the live log only once that test ends. When a verification ends during the green rabbit test, with status 2, `pym` never opens it.
2. Read the line that `pym` writes to standard error after the green rabbit test. It starts with `Opening the live HTML log in a browser`, and holds the address of the server that sends the page each result, on `127.0.0.1`, and the path of a page to open if no browser opens. The port and the path differ in each verification, because the system gives the server a free port and `pym` makes a new temporary folder each time.
3. In the browser that `pym` opens, read the list of red rabbits. Each red rabbit that `pym` runs through your [poka-yokes](../reference/glossary.md#poka-yoke) is listed as [`Pending`](../reference/glossary.md#pending) until it gets its status. Each one that `pym` doesn't run through them, such as one with [no controls](../reference/glossary.md#nocontrols) or one that a [deviation permit](../reference/glossary.md#deviation-permit) covers, is listed with its status from the start.
4. Start on a [miss](../reference/glossary.md#miss) as soon as it shows, if you like: open the red rabbit's change in the page and choose its [countermeasure](../reference/glossary.md#countermeasure), as [How to choose a countermeasure for a miss](answer-a-miss.md) shows. `pym` sends each red rabbit's status once, when it is final, so the status you read won't change before the verification ends.
5. When the verification ends, read the summary in your terminal as usual. Your browser goes on showing the page as it last was, but `pym` stops its server and deletes the page's folder, so the browser can't load the page again if you reload it or open its path. For a log to keep, read `reports/mutation/mutation.html`, which the `html` reporter writes by default.

With the live log or without it, a verification has the same results, the same miss rate, and the same exit status. `open-report` isn't among the options that stored results rest on, either, so turning it on or off doesn't keep `pym` from reusing them (see [How to reuse the results of the last verification](reuse-results.md)).

## If no browser opens, or the log stops

`pym` opens the page with the system's program for opening a file: `open` on macOS, Explorer on Windows, and `xdg-open` elsewhere.

- If that program runs but no browser appears, as on a computer with no desktop, open the path that `pym` printed in a browser on that computer while the verification goes on.
- If `pym` can't start that program, it writes `pym didn't open a browser:`, the reason, and the path to open yourself.
- If `pym` can't open the live log at all, it writes `pym can't open the live HTML log in a browser, because` and the reason, such as a server that failed to start.
- If the server can't keep up with the results, `pym` stops it and writes `pym ended the live log's server, because` and the reason. The page in your browser keeps what it shows, and gets no more results.

In each case the verification goes on, and finishes as it would without `--open-report`.

The server listens only on `127.0.0.1`, so a browser on another computer can't reach it, and the page's address holds a random token that `pym` makes for each verification, so the server refuses a request that doesn't have it.

## When the live log helps

Turn it on when a verification takes long enough that waiting for its end slows you down: at your desk, with a scope of many files, you can read the first misses and start on their countermeasures while the rest of the red rabbits run through your poka-yokes. For a verification of one file that ends in seconds, you read the same in the clear-text log in your terminal, sooner. In CI, leave it off and keep the HTML log as one of the job's files, as [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md) shows.
