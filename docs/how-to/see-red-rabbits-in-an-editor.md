# How to see red rabbits in your editor

![Pym, the red rabbit, taps a brass telegraph key, sending pulses along a wire to a bench of instruments whose lamps light up.](../images/telegraph-key.webp)

This guide shows how to set up Stryker Mutator's extension for Visual Studio Code to start `pym serve stdio`, so that the editor lists the [red rabbits](../reference/glossary.md#red-rabbit) of your Ruby files, and `pym` runs them through your [poka-yokes](../reference/glossary.md#poka-yoke) when you ask, while you work. To learn the loop of writing a poka-yoke while the editor shows its red rabbits, follow [See red rabbits while you write poka-yokes](../tutorials/see-red-rabbits-while-you-write.md) instead.

You start with:

- `pym` installed, so that `pym --version` prints its version in your project's folder ([How to install Poka-Yoke Mutation](install-pym.md)).
- A project that `pym verify` can verify, with its configuration file.
- Visual Studio Code 1.110 or later, with the extension **Stryker Mutation Testing** (`stryker-mutator.stryker-mutator`) installed from the Visual Studio Marketplace or Open VSX.

## Find the path of `pym`

The extension starts the program whose path you give it, and it doesn't look for that program on your `PATH`: it reads a path that isn't absolute as relative to the folder it starts `pym` in. Give it the absolute path of the `pym` that runs in your terminal.

On Linux and macOS:

```sh
command -v pym
```

On Windows, in PowerShell:

```powershell
where.exe pym
```

On Windows, RubyGems writes two files for `pym`, and `where.exe` prints both. Take the one that ends in `.bat`: the extension starts the server through `cmd.exe` there, and `cmd.exe` runs the `.bat` file, not the file without an extension.

## Set the extension's settings

In your project's folder, add these settings to `.vscode/settings.json`, with the path you found in place of the one shown:

```json
{
  "strykerMutator.server.path": "/home/you/.gem/ruby/4.0.0/bin/pym",
  "strykerMutator.server.args": ["serve", "stdio"],
  "strykerMutator.watchPattern": "**/*.rb"
}
```

In JSON, write each backslash of a Windows path twice, as in `"C:\\Ruby40-x64\\bin\\pym.bat"`.

| Setting | Value for `pym` | Why |
| - | - | - |
| `strykerMutator.server.path` | The absolute path of `pym` | The extension's default, `node_modules/.bin/stryker`, is the path of another program. |
| `strykerMutator.server.args` | `["serve", "stdio"]` | The default already; the extension talks to the server only on standard input and output. |
| `strykerMutator.watchPattern` | `"**/*.rb"` | The extension asks `pym` for a file's red rabbits again when a file that this pattern matches changes. Its default matches only JavaScript and TypeScript files. |
| `strykerMutator.server.workingDirectory` | The project's folder, if it isn't the folder you opened | `pym` takes the folder it starts in as the project's root, and reads `.config/pym/config.kdl` there. The default, `.`, is the folder you opened. |
| `strykerMutator.server.configFile` | A configuration file other than `.config/pym/config.kdl` | `pym` reads the file at the path you give here, which has to be inside the project's root. |

The extension restarts `pym` whenever you change one of its settings.

To give `pym serve` the flags of `pym verify` for every verification the extension asks for, put them after `--` in `strykerMutator.server.args`, such as `["serve", "stdio", "--", "--concurrency", "2"]`. Name the configuration file with `strykerMutator.server.configFile`, not with `--config-file`: `pym serve` refuses `--config-file` after `--`, because the extension sends the file's path when it starts `pym`.

## Run red rabbits through your poka-yokes from the editor

1. Open the **Testing** view. Once `pym` has started, the extension lists the red rabbits of every file in your [scope](../reference/glossary.md#scope), by file.
2. Run a red rabbit, a file's red rabbits, or every red rabbit from the **Testing** view, or open a Ruby file and run **Stryker Mutator: Run Mutation Tests for File** from the Command Palette. The extension adds that command to the right-click menus of JavaScript and TypeScript files alone, so for a Ruby file, use the Command Palette.
3. Read each red rabbit's result at its line. The extension shows each status in the words of the log's schema, which Stryker Mutator's tools share: a red rabbit [rejected](../reference/glossary.md#rejected) shows as `Killed`, one [falsely accepted](../reference/glossary.md#falselyaccepted) as `Survived`, and one with [no controls](../reference/glossary.md#nocontrols) as `NoCoverage` ([Reporters and their logs](../reference/reporters-and-logs.md) has every status's name in the schema).

For a verification that the extension asks for, `pym` doesn't write the logs under `reports/`, doesn't store or reuse results for [`incremental`](../reference/pym-config-kdl.md), and doesn't open the live HTML log, whatever the configuration file says, so that a verification of part of your code never replaces a whole one's logs or stored results.

If the **Testing** view stays empty, open the **Output** panel and choose **Stryker Mutator**. It shows the path and folder the extension started `pym` with, and every line that `pym` writes to standard error, such as a mistake in the configuration file.

## Serve a client that connects over TCP

Some clients of the Mutation Server Protocol connect to a server that is already running instead of starting one. For such a client, start `pym serve socket` yourself, in the project's folder:

```sh
pym serve --port 0 socket
```

With `--port 0`, the system chooses a free port, and `pym` writes the address to standard error, such as `Listening on 127.0.0.1:43941. Any user of this computer can connect. The first connection is served, and the server ends when it does.` Give the client that address. `pym` serves the first client that connects, and stops listening then.

Anyone who can reach the socket can connect to it and have `pym` run your project's poka-yokes: any user of the computer for a loopback address such as `localhost`, the default of `--address`, and any computer that reaches the address for another. On a computer that other people share, use `pym serve stdio`.

`pym serve`'s entries in [The `pym` command](../reference/pym-command.md) have every flag and exit status of both channels.
