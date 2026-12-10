# How to upgrade Poka-Yoke Mutation

This guide takes a project that already runs `pym` to a later release of **Poka-Yoke Mutation**, and checks the project's configuration file and stored results against that release. To install `pym` for the first time, see [How to install Poka-Yoke Mutation](install-pym.md).

## Read what changed

Before you install, read the entries of [the changelog](../../CHANGELOG.md) for every release after the one you have. `pym --version` prints the one you have:

```sh
pym --version
```

Look under **Changed** and **Removed** for options, flags, and output that your project or your CI job uses. When a release changes what a project needs, such as the oldest Ruby that runs your poka-yokes, its entry says so; [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md) lists what the release supports.

## Install the later release

Each release has one `pym` gem for each system, with a `SHA256SUMS` file, on the [releases page](https://github.com/setdef/PokaYokeMutation/releases). Download the gem for your system, and check it against `SHA256SUMS` as you did when you installed `pym`. Then install it the way you installed the release you have.

### If you installed with `gem install`

1. In the folder that holds only the downloaded gem, install it:

   ```sh
   gem install --local ./pym-*.gem
   ```

   RubyGems keeps the release you had beside the later one, and the `pym` command runs the later one.

2. Check that `pym --version` prints the later release's version.

3. To remove the earlier releases, run `gem cleanup pym`.

### If your Gemfile lists `pym`

1. Put the later release's gem where your bundle installs `pym` from. If that is the project's `vendor/cache` folder, replace each `pym` gem there with the later release's gem for the same system.

2. Update the bundle's `pym`, and only it:

   ```sh
   bundle update pym --local
   ```

   Leave out `--local` when your bundle installs `pym` from a gem server rather than `vendor/cache`. Bundler prints `Installing pym` with the later version and the one it replaced, and `Gemfile.lock` lists the later version.

3. Commit `Gemfile.lock`, with `vendor/cache` if it holds the gem, so that your CI job and everyone else on the project run the same release.

4. Check that `bundle exec pym --version` prints the later release's version.

## Check the configuration file

Run a [verification](../reference/glossary.md#verification) with the later release:

```sh
pym verify
```

When an option that you set in `.config/pym/config.kdl`, or in the file that you name with `--config-file`, has another name or takes other values in the later release, or is gone from it, `pym` stops with exit status 2 and names the option and the file. For an unknown name, it suggests the nearest option it has. Change the file as the changelog's entry says, and run `pym verify` again. [The configuration file](../reference/pym-config-kdl.md) lists each option and what `pym` refuses.

Check your CI job's `pym` command the same way: `pym` stops with exit status 2 too for a flag that has another name in the later release, or is gone from it.

## Let the stored results be replaced

With [`incremental`](../reference/pym-config-kdl.md#incremental) on, `pym` stores each verification's results in `reports/pym-incremental.json`, and reuses them only when the release of `pym` that runs is the one that stored them. So the first verification after an upgrade runs every [red rabbit](../reference/glossary.md#red-rabbit) through your [poka-yokes](../reference/glossary.md#poka-yoke) again, and says why in the line after the [green rabbit test](../reference/glossary.md#green-rabbit-test)'s:

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: another version of pym stored them.
```

You don't need to delete the file or use `force`. `pym` replaces the whole file with that verification's results, and reuses them in the verifications after it. Results that the earlier release stored for other options, such as a verification of one file with `-s`, go with the old file.

That first verification takes as long as one without stored results. To keep it out of your CI job's time, run it once on your computer or in a separate job, and keep its file where your CI job gets the stored results from. If your CI saves the file only under a cache key that it hasn't seen before, add the version that `pym --version` prints to the key: otherwise each job gets the earlier release's file back, and `pym` runs every red rabbit through your poka-yokes again in every job. [How to verify only what changed since the last verification](reuse-results.md) covers keeping the stored results between CI runs.
