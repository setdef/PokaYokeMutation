# The mutation server

`pym serve` answers an editor in the [Mutation Server Protocol](https://github.com/stryker-mutator/editor-plugins/tree/main/packages/mutation-server-protocol). The server is `PokaYokeMutation::Orchestrator::MutationServer`, the limit that a request puts on a verification is a `Scope::_Target`, and the command and its channels are in `lib/pym/orchestrator/cli/serve/`. Their doc comments say what each class does.

## What it follows

The protocol defines three requests, `configure`, `discover`, and `mutationTest`, and one notification, `reportMutationTestProgress`. It has no request to cancel a verification or to end the server, and it says nothing about errors. The VS Code plugin is the one client in the editor-plugins repository, and two of its habits shape the server: it keys a red rabbit by its language construct, location, and replacement, never by its `id`, and it merges the results of the answer to `mutationTest` with those of the notifications. StrykerJS's server is the other implementation to compare with.

## One process and one thread

The server reads a request, does it, writes the answer, and reads the next, so one verification runs at a time, and a request that comes during a verification waits until it ends. A verification is the one that `pym verify` runs, in the same process, with the same isolation adapters, so it starts and ends the processes that `pym verify` starts and ends.

The server writes JSON-RPC 2.0 and the protocol's framing itself, because Ruby's standard library has JSON and no JSON-RPC. The limits on a header and a body keep a client from making the server hold more than they allow.

A channel is only where one client's bytes come from and go to: standard input and output for `stdio`, one connection for `socket`. Everything after that, from the framing to the stop when the input ends, is the same code for both. Under `stdio`, the verification's lines go to standard error, so that standard output holds the protocol's messages alone.

## How a request limits a verification

A request lists files and folders, each with an optional range, or red rabbits that an earlier `discover` gave. The verification takes them as a target beside the config: it instruments only the files that both the target and `scope` keep, and plans, runs, and reports only the red rabbits that the target keeps. `discover` stops once the red rabbits are made, without starting a process. Two other ways lost:

- **Rewriting the `scope` patterns,** as StrykerJS turns each file into a pattern. A path from an editor would have to be escaped as a glob, which differs between systems, and a range or a named red rabbit is no glob.
- **A filter in the instrumenter,** as StrykerJS's skips the nodes outside a range. A file that the target keeps is instrumented whole, and a red rabbit that the target leaves out has a switch that no red rabbit test makes active. That costs the switches, and keeps one way to instrument a file.

A range keeps the red rabbits whose location lies within it, as StrykerJS's `locationIncluded` does. Keeping those that overlap it lost: a range of one line would keep a red rabbit that empties the whole method around it.

A named red rabbit is known by its file, location, language construct, and replacement, as the plugin knows it. An ID numbers one walk of the files in one verification, so another verification, of other files or of an edited file, numbers it otherwise. A named red rabbit that has changed since `discover` keeps nothing.

A request whose target keeps none of the red rabbits still runs the green rabbit test, which comes before the plan in every verification.

## Nothing kept between requests

The server keeps the path of the configuration file that `configure` named, and nothing else. An editor saves files between requests, and a server that kept instrumented files would have to tell which of them changed before it trusted one; reading a file again costs only Prism's parse. StrykerJS builds every part again for each request too.

## The verification's reporters

A request's verification has the server's two reporters and none of the configuration's. `Progress` sends each result as a notification, and `Hangup` stops the verification when the input ends. The answer to `mutationTest` leaves the results out, as StrykerJS's does, because the plugin would show each result twice. A request also doesn't read or store `incremental` results, and doesn't open the live HTML log: a verification of part of the plan would replace a stored run or a log of the whole with those of a part. It ignores `green-rabbit-test-only` as well, because an editor asks for the result of each red rabbit.

## The end of the input

The end of the input, standard input or the connection, ends the server. Between requests it exits with status 0. During a verification, `Hangup` reads what the input holds, without waiting, at each event, and once the input has ended it stops the verification as `TERM` does, through `Signals#stop`, so the cleanup and its time limit are those of a signal, and the server exits with status 143.

This matters on Windows, where the plugin starts the server through a shell and ends the shell's process, not the server's, so the end of the input is the one sign of the end that the server gets. A verification doesn't hear an event while one red rabbit test runs, so the stop comes when that test ends, at its time limit at the latest. Three other ways lost:

- **A thread that reads the input.** [Time limits and kills](loading-and-isolation.md#time-limits-and-kills) says why the orchestrator starts none.
- **A separate process that reads the input and signals the server.** On Windows, Ruby can't send `TERM` to another process, and `KILL` would leave the verification's files.
- **The input among what the isolation adapters wait on.** The adapters would have to know the server.

## Paths from the client

A path from the client counts from the root unless it is absolute, and compares by its real path, as the scope's boundary compares paths. A path selects only files that `scope` selects, and those lie inside the root, so no path reaches outside it. A `~` is a folder's name, since no client means the user's home. The configuration file of `configure` is the one path that the server reads as named, so it has to lie inside the root.

## The socket

The protocol requires both channels, so the server serves `socket` though it can't tell who connects: the protocol has no way for a client to prove who it is. A socket on the loopback interface is open to every user of the computer, who could run the project's poka-yokes with the rights of the user who started the server; one on another interface is open to every computer that reaches it. The server says so, and keeps that time short:

- **One client.** The server accepts one connection, closes every listening socket at once, and ends when that connection ends, as `stdio` ends with its input. StrykerJS accepts any number and ends only when stopped. A server that stayed open would be open to everyone for as long as it ran, a crashed plugin's server included, and a second client's verification would stop without the line and the time limit that a process gives only its first signal.
- **Every address of the name.** `TCPServer.new("localhost", port)` listens on the first address of the name that is free, so a program that holds the port on one address leaves the server on another with no error, though the protocol says a port in use is an error. The server listens on every address of the name, on one port, and stops with status 2 when any of them is in use. It skips an address that no interface of the computer has, such as `::1` on a computer without IPv6, as long as another address listens. `Socket.tcp_server_sockets` lost because it skips any address that can't listen, which is the first-free behavior again.
- **The line says who can connect,** from the addresses the system bound, not the words of `--address`: any user of this computer when every address is a loopback address, and any computer that reaches it otherwise. A secret that the client sends lost, because the protocol has no field for one.
- **`--port 0` is a port.** The system chooses it, every address of the name takes it, and the line gives it, so a program that starts the server finds the port without a race.

## What it doesn't do

- It doesn't cancel a verification on request; the protocol has no such request.
- It doesn't answer two requests at once, or reuse what an earlier request found.
- It doesn't serve a second client under `socket`.
- It doesn't tell who connects to the socket.
- It writes each message whole and waits for the output to take it, so a client that never reads holds the server.
