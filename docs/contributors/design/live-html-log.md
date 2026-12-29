# The live HTML log

With `open-report`, a browser shows a verification's log while the red rabbits run through the poka-yokes. Two programs take part: the reporter and its session, in `lib/pym/orchestrator/reporters/live_log/`, and the server, `lib/pym/live_log_server/`, which runs in a separate process. Their doc comments say what each class does.

## What it follows

mutation-testing-elements describes real-time reporting in `docs/implementing-real-time-reporting.md`: a log whose red rabbits not yet run have the status `Pending`, the `sse` property of the component that holds the address of the events, a `mutant-tested` event for each result, a `finished` event at the end, and every earlier event sent again to a page that connects again. The server follows each of them. Stryker.NET opens its report as testing starts, and the option's name comes from Stryker4s; StrykerJS has no such option.

Stryker.NET writes its page to a file and serves the events with `Access-Control-Allow-Origin: *`, as the mutation-testing-elements page suggests for a page opened from a file. `pym` serves the page as well, and doesn't send that header ([Who may read the log](#who-may-read-the-log)).

## A server in a separate process

The server runs in a separate Ruby process, with neither RubyGems nor `RUBYOPT`, and loads only `socket`, `ipaddr`, and the server's files. One thread there waits on everything at once with `IO.select`: the listening socket, the pipe from the verification, and each browser's connection. Three other places lost:

- **A thread in the orchestrator.** [Time limits and kills](loading-and-isolation.md#time-limits-and-kills) says why the orchestrator doesn't start a thread.
- **The reporter, between events.** A reporter runs only when an event comes, so a browser that connects while one red rabbit test takes a minute would wait that minute for the page.
- **The wait of the isolation adapters.** The adapters would have to know a reporter.

Ruby's standard library has no HTTP server, and the orchestrator's dependencies live in the Fledge app ([ADR 0016](../decisions/0016-the-orchestrator-ships-as-a-fledge-app-in-gems-that-fledge-writes.md)), so a server gem would be one more gem to build into every platform's app, for a server that answers two paths for one browser. The server reads only the head of each request, and doesn't keep a connection alive for a second request.

## Its life

The server's standard input ties its life to the verification's. Its first line is the token, each later line is a result, and its end means that the verification has ended: the server sends `finished`, takes no more connections, and ends once each page has what waits for it, or a short time later. When the orchestrator ends any other way, `KILL` included, the system closes the pipe, so the server never outlives `pym`. The server is in a separate process group, so a terminal's Ctrl-C reaches only `pym`, which ends the server after the cleanup has ended the verification's other processes.

The verification never waits for the server. The session writes each line without waiting, and keeps what the pipe doesn't take in memory until the server reads it. The session ends a server that falls too far behind, and writes one line on standard error that says so; the page keeps what it shows. On the server's side, the server drops a page that reads nothing the same way, and its browser connects again and hears every event from the start. A write that waits with a time limit lost: the verification would stall for as long as the limit on a server that has stopped reading, and a limit short enough not to stall would drop a server that is only busy, as one is while it reads the results that `incremental` reuses, which all come at once.

## Who may read the log

The page holds the project's source and each red rabbit's replacement, so it is for the browser of the user who ran `pym` alone. Every other user of the computer can connect to a port on the loopback interface, and every page in the user's browser can send requests to one. So:

- **The server listens on `127.0.0.1` alone,** at a port that the system chooses. Nothing outside the computer reaches it, and Windows Defender Firewall doesn't ask about it. `localhost` lost, because on macOS it resolves to `::1` first, and a browser that tries the other address would find nothing.
- **The page and its events share one origin,** `http://127.0.0.1:PORT/TOKEN/` and its relative address `events`, so no answer needs an `Access-Control-Allow-Origin` field, and a browser doesn't let a page of another origin read an answer.
- **A random token is part of every path,** and the server compares it over every byte. A request without it gets `404`.
- **A request whose `Host` isn't the server's address gets `403`,** which turns away a page of another site whose name a DNS answer points at `127.0.0.1`.
- **A request with another `Origin` gets `403`,** so a page that learned the token still reads nothing.

The token reaches the server on its standard input, and the browser through a file in a folder that only the user can read, because the system shows every process's arguments to every user ([the security rules](../../../CONTRIBUTING.md#security)). The browser gets the path of that file, whose page sends it on to the address and asks it to send no `Referer`, so that a link in the log never hands the token to a site. A verification that `KILL` ends leaves the folder, with a token that opens nothing once the server has gone.

## Opening the browser

The session starts the system's program that opens a file, with the file as one argument and no shell, in a separate process group: `/usr/bin/open` on macOS, `xdg-open` elsewhere on Unix, and `explorer.exe` on Windows. On Windows every process that `pym` starts is in the job that ends with `pym` ([What a verification left on Windows](loading-and-isolation.md#what-a-verification-left-on-windows)). `explorer.exe` hands the file to the Windows shell that already runs, outside the job, so a browser that it starts outlives `pym`. `ShellExecuteW` and `rundll32` start the browser inside the job, and `cmd.exe /c start` puts a shell between the session and the path. `explorer.exe` exits with status 1 whether it opened the file or not, so on Windows the session can't tell that no browser opened.

## The first page

The reporter opens the page when it hears `PlanReady`, the first moment at which every red rabbit's fate is known: each that will run is `Pending`, and each that won't already has its status. A red rabbit with no controls never runs through a poka-yoke, so its status never changes. Opening when the files are read lost, because the plan doesn't exist yet, and a verification that doesn't find a poka-yoke under `allow-empty` would end with no event that ends the server.

A file whose name isn't valid UTF-8 keeps the page from opening, because JSON holds only UTF-8 text, and the verification goes on without the page, which only shows as it happens what the verification writes elsewhere too.

## What it doesn't do

- It doesn't serve the page once the verification has ended.
- It doesn't open a browser in Windows from WSL.
- It doesn't listen on an IPv6 address.
