# How to install Poka-Yoke Mutation

This guide installs `pym`, the command of **Poka-Yoke Mutation**, for a Ruby project that has a bundle: a `Gemfile` (or `gems.rb`) and its lockfile, with `bundle install` already run. When you finish, `pym --version` prints the version, and `pym verify` runs your [poka-yokes](../reference/glossary.md#poka-yoke) on your project's Ruby, inside your project's bundle.

The examples use Acme's shop, a Ruby library with Minitest poka-yokes, on a Mac with Apple silicon. On Linux and Windows the steps are the same, with the gem for your Ruby's platform; where a command differs, the step shows each.

## Before you start

Check that your computer and your project's Ruby are on [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md). That page lists the platforms that a gem is published for and the Rubies that `pym` supports. RubyGems refuses to install the gem on a Ruby older than 3.3.

## Download the gem for your Ruby's platform

`pym` comes as a platform gem: one gem for each platform, which holds `pym` and the Ruby that runs it, so each gem is tens of megabytes. Nothing of it goes into your project's bundle.

1. Open the latest release on the [releases page](https://github.com/setdef/PokaYokeMutation/releases).
2. Find the platform of your project's Ruby. In your project's folder, where a Ruby version manager picks the project's Ruby, run the command below. It uses double quotes, so that it runs in cmd.exe and PowerShell as well as in Bash, Zsh, and Fish:

   ```console
   $ ruby -e "puts Gem::Platform.local"
   arm64-darwin-27
   ```

   The gem has to match the platform of that Ruby, which can differ from the platform of your computer. On macOS, the Rubies of one Mac can print different numbers after `arm64-darwin-`, such as `arm64-darwin-25` and `arm64-darwin-27`. The gem's name ends with `arm64-darwin`, with no number, and it fits each of them.

   > **Warning:** RubyGems installs a gem for another platform than your Ruby's without an error, and `pym` then stops with `Gem::GemNotFoundException`: `can't find gem pym (>= 0.a) with executable pym`. A Windows computer with an ARM64 processor can run a Ruby built for x64, under emulation. That Ruby prints `x64-mingw-ucrt`, so it needs the `x64-mingw-ucrt` gem, and the `aarch64-mingw-ucrt` gem, which is the one for the computer's processor, fails that way on it.

3. Download the gem whose name ends in that platform, such as
   `pym-0.1.1-arm64-darwin.gem` for `arm64-darwin-27` or
   `pym-0.1.1-x64-mingw-ucrt.gem` for `x64-mingw-ucrt`. [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md#systems) lists the platforms. Download `SHA256SUMS` from the same release.
4. Check the gem against `SHA256SUMS`, in the folder where you downloaded both.

   On macOS:

   ```sh
   shasum -a 256 --ignore-missing -c SHA256SUMS
   ```

   On Linux:

   ```sh
   sha256sum --ignore-missing -c SHA256SUMS
   ```

   Each prints the gem's name followed by `OK`:

   ```text
   pym-0.1.1-arm64-darwin.gem: OK
   ```

   On Windows, in PowerShell, `Get-FileHash` prints the gem's SHA-256 in capital letters. Compare it with the gem's line in `SHA256SUMS`, which has the same digits and letters in lowercase:

   ```powershell
   Get-FileHash .\pym-0.1.1-x64-mingw-ucrt.gem
   ```

   If the two differ, delete the gem and download it again. Don't install a gem whose hash doesn't match.

## Install the gem with your project's Ruby

`pym` runs your poka-yokes on the Ruby that starts `pym`, which is the Ruby that you install the gem with. So install it with the Ruby your project uses.

1. In a terminal, go to your project's folder. If you use a Ruby version manager, such as rbenv, chruby, asdf, or mise, it then picks the project's Ruby, as it does for `bundle exec rake test`.
2. Check that `ruby -v` prints the version your project uses.
3. Install the gem from the file you downloaded, with `--local`, so that RubyGems installs that file and doesn't look for `pym` on RubyGems.org:

   ```console
   $ gem install --local --no-document ~/Downloads/pym-0.1.1-arm64-darwin.gem
   Successfully installed pym-0.1.1-arm64-darwin
   1 gem installed
   ```

   On Windows, give the path to the `.gem` file the way your shell writes paths.

If the folders of your projects use more than one Ruby, install the gem with each Ruby whose poka-yokes you verify.

## Check that `pym` runs

In your project's folder, run `pym --version`. It prints the version of the gem:

```console
$ pym --version
0.1.1
```

Then start a [verification](../reference/glossary.md#verification). Without a configuration file, `pym verify` takes each option's default; [`pym init`](../reference/pym-command.md) writes the file if you want one first. Run `pym` by name, not through `bundle exec`:

```sh
pym verify
```

`pym` first runs your poka-yokes on your unchanged code, in the [green rabbit test](../reference/glossary.md#green-rabbit-test). A line that starts with `In the green rabbit test` shows that `pym` started your project's Ruby, set up your bundle, and loaded your poka-yokes:

```text
In the green rabbit test, 2 poka-yokes accepted your unchanged code in 0 seconds: 1 ms inside the poka-yokes and 0 ms outside them, which pym adds to each red rabbit's time limit.
```

To check the setup without waiting for every red rabbit to run through your poka-yokes, end the verification after the green rabbit test, with [`green-rabbit-test-only`](../reference/pym-config-kdl.md#green-rabbit-test-only):

```sh
pym verify --green-rabbit-test-only
```

Its log lists the poka-yokes that `pym` found, and its table lists the files that `pym` made red rabbits from.

If `pym` ends with exit status 2 before that line, [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md) has what to do for each cause.

## Install the man page and the shell completions

The gem holds a man page and a completion script for each of five shells, in its `man` and `completions` folders. `gem contents pym` lists them with the gem's other files. To read the man page without installing it, give `man` its path:

```sh
man "$(gem contents pym | grep '/man/pym.1$')"
```

To install the man page, copy `man/pym.1` into a `man1` folder on your `MANPATH`, such as `~/.local/share/man/man1`.

The completion scripts finish `pym`'s commands, flags, and the values of flags when you press Tab. Each script gives `pym`'s command line to the `usage` command, version 7.5.0 or later, every time you press Tab, so [install `usage`](https://usage.jdx.dev/) first. Then install the script for your shell:

| Shell | Script | Install it by |
| - | - | - |
| Bash | `completions/pym.bash` | Adding `source` and the script's path to `~/.bashrc`, after the line that loads [bash-completion](https://github.com/scop/bash-completion). |
| Zsh | `completions/_pym` | Copying the script into a folder on your `fpath`, before the `compinit` line of `~/.zshrc`. |
| Fish | `completions/pym.fish` | Copying the script into `~/.config/fish/completions`. |
| Nushell | `completions/pym.nu` | Adding `source` and the script's path to your Nushell `config.nu`. |
| PowerShell | `completions/pym.ps1` | Adding a dot-source of the script, a `.` and the script's path, to your `$PROFILE`. |

Start a new shell, and press Tab after `pym ver`.

## Which Ruby and which bundle `pym` uses

`pym` uses two Rubies, and you choose only one of them:

- **The Ruby inside the gem** runs `pym` itself, which reads the configuration, makes [red rabbits](../reference/glossary.md#red-rabbit), and writes the logs. `pym` never loads your project's code on that Ruby, so its version doesn't matter to your project.
- **The Ruby that starts `pym`** runs your poka-yokes. When you type `pym`, RubyGems starts it with the Ruby that installed the gem, and `pym` hands that Ruby's path and version to every process that runs your poka-yokes. If that Ruby is older than 4.0, `pym` prints a line on every verification that says so, with a link to the problems known on it.

Each process that runs your poka-yokes sets up your project's bundle, as `bundle exec` would: from the file whose path is in `BUNDLE_GEMFILE`, or else from the `Gemfile` or `gems.rb` in the folder where you run `pym`, or in the nearest folder above it that has one. In a project with neither, `pym` runs your poka-yokes without Bundler.

So run `pym` by name, and leave it out of your `Gemfile`. `bundle exec pym` stops with `can't find executable pym for gem pym` when your bundle doesn't list `pym`, and Bundler can't add `pym` to a bundle, because RubyGems.org doesn't have the gem. In a script or a CI job, install the gem with the job's Ruby as this guide does, then call `pym` by name.

When your project moves to another Ruby, install the gem with that Ruby too: a gem installed with one Ruby isn't installed for another, and the `pym` command comes with the gem. [How to upgrade Poka-Yoke Mutation](upgrade-pym.md) covers installing a later release, and [The `pym` command](../reference/pym-command.md) describes every command and flag.
