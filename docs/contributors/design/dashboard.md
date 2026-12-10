# The dashboard reporter

The `dashboard` reporter puts a verification's log on the Stryker Dashboard. Its parts are in `lib/pym/orchestrator/reporters/dashboard/`, and their doc comments say what each does.

## Which source it follows

Two sources describe what a dashboard reporter does: the Stryker website's [dashboard page](https://github.com/stryker-mutator/stryker-mutator.github.io/blob/develop/docs/General/dashboard.md), which says it works alike in every Stryker, and StrykerJS's source, which gives the details the page leaves out, such as each CI provider's variables. Where the two disagree, the reporter follows the page, because the page is the promise that every Stryker makes, and Stryker4s and Stryker.NET follow it too. They disagree in two places, and both catch someone who copies a setting from StrykerJS:

- **The base URL.** The page's default is the bare host, and the page's request adds `/api/reports/` after it. StrykerJS's default ends in `/api/reports`. A `dashboard.base-url` copied from StrykerJS therefore reaches `/api/reports/api/reports/…`.
- **Slashes in the project and the version.** The page says they stay as they are, so `feat/logging` is a version. StrykerJS escapes the version's slashes.

The comments at each of these places cite the page, because each is a constraint from outside the project.

## The request

The request is the standard library's `Net::HTTP`, which the reuse rule in [CONTRIBUTING.md](../../../CONTRIBUTING.md#writing-code) puts ahead of a gem, and which verifies TLS certificates by default. It departs from what StrykerJS's HTTP client does in two ways, each for a reason that the code alone doesn't show:

- **One time limit for the whole request.** `Net::HTTP` limits each wait by itself, so a server that sends a byte a minute never passes a read limit. The request runs inside one `Timeout.timeout`.
- **No redirect.** A client that follows a redirect sends the same headers to the address it was sent to, and so sends the API key to an address the user never chose.

Text that comes from the network goes into a line on standard error escaped and cut short, because a terminal acts on control characters.

## The API key

`STRYKER_DASHBOARD_API_KEY` is an environment variable because every Stryker reads it there, and every child process inherits the environment. The project's poka-yokes run with the user's rights, so `pym` keeps the key from every process it starts: each place that starts a process takes its environment from `SharedKernel::Protocol::ChildEnvironment`, which unsets the key, whichever reporters the verification has. A user who sets the key for CI has it set for every verification.

The trap is a new place that starts a process. It has to take its environment from `ChildEnvironment` as well, and it needs a test that checks that environment.

Deleting the variable from `ENV` before any process starts would ask nothing of each place, but it changes global state that other code in the process reads.

## A failed upload

StrykerJS logs a failed upload as an error and goes on, so the exit status doesn't change. This reporter does the same: every failure of the request becomes one line on standard error, and the verification goes on. The line isn't a log message, so no log level hides it ([Lines on standard error](architecture.md#lines-on-standard-error)).

## What it doesn't do

- It reads only the CI providers that StrykerJS reads.
- It doesn't retry a request.
- It sends the log once, when the verification completes.
