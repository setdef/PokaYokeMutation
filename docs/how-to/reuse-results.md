# How to verify only what changed since the last verification

![Pym, the red rabbit, pulls a chain over a pulley to lower a glowing green crystal into a stone vault that already holds two green crystals. At the far end of the gears, a lever cracks a red crystal.](../images/crystal-vault.webp)

When a [verification](../reference/glossary.md#verification) takes too long for your loop or your CI build, turn on [`incremental`](../reference/pym-config-kdl.md#incremental). `pym` then stores the results of each verification in `reports/pym-incremental.json`, and in the next one it reuses the results that still hold, so it runs fewer [red rabbits](../reference/glossary.md#red-rabbit) through your [poka-yokes](../reference/glossary.md#poka-yoke). This guide starts from a project that `pym verify` already verifies, and ends with the stored results kept between CI runs, and thrown away when you no longer trust them.

The examples come from Acme's shop with coupons, the project in [`docs/examples/shop/coupons/`](../examples/shop/coupons/).

## Turn on incremental

Add `incremental` to your configuration file, `.config/pym/config.kdl`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
incremental #true
```
<!-- SPDX-SnippetEnd -->

To try it for one verification first, give the flag instead: `pym verify --incremental`.

Run `pym verify`. The first verification has nothing to reuse, so `pym` runs every red rabbit through your poka-yokes, and says why on standard error, after the [green rabbit test](../reference/glossary.md#green-rabbit-test)'s line:

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: no results are stored there yet.
```

Run `pym verify` again without changing anything. This time `pym` reuses every stored result:

```text
Reusing the stored results of 50 red rabbits from the verification of 2026-12-06 22:55:54 UTC: none of the files, options, or Ruby that those results rest on has changed, so pym doesn't run those red rabbits through your poka-yokes again.
```

`pym` lists a reused red rabbit in the log as it does any other, with its status. In the JSON and HTML logs, its status reason starts with the verification that `pym` reused it from.

## Read what `pym` reused

Read that line after each verification. It says what `pym` reused, what it ran, and why. Three cases cover what you'll see.

**You changed only files of poka-yokes.** `pym` runs the red rabbits that the changed poka-yokes reach, the [static red rabbits](../reference/glossary.md#static-red-rabbit), and any without a stored result, and reuses the rest. Here is the line after you strengthen an assertion in `test/coupon_test.rb`:

```text
Reusing the stored results of 32 red rabbits from the verification of 2026-12-06 22:55:54 UTC, running 18 red rabbits through your poka-yokes, and storing the results in reports/pym-incremental.json: only files of poka-yokes changed since the verification of 2026-12-06 22:55:54 UTC, so the red rabbits that run through your poka-yokes are those that the changed poka-yokes reach, the static ones, and any without a stored result.
```

**You changed anything else that the results rest on.** `pym` runs every red rabbit through your poka-yokes again, and says what changed: the files in [scope](../reference/glossary.md#scope), the options that the results rest on, the project's Ruby, the Ruby or the Prism that `pym` runs with, or the files that your poka-yokes loaded. After you change one file in scope, `pym` runs every red rabbit through your poka-yokes again, not only that file's. Here is the line after you add a comment to `lib/coupon.rb`:

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: the files in scope changed since the verification of 2026-12-06 22:56:02 UTC.
```

When you change an option that only affects what `pym` does with the results, such as `reporters`, `zone.yellow`, `zone.red`, or `andon`, `pym` still reuses them. When you change one that affects how it runs red rabbits through your poka-yokes, such as `concurrency` or a time limit, it runs every red rabbit again, so give each verification whose results you want to reuse the same values. [About reusing stored results](../explanation/stored-results.md) explains what a stored result rests on, and why.

**You changed the options for one verification.** `pym` keeps the results of each set of options in the same file. So you can verify one file with `pym verify -s lib/invoice.rb` while you work on it, and the next `pym verify` of the whole scope still reuses the results stored for the whole scope.

## Keep the stored results between CI runs

Keep `reports/pym-incremental.json` out of Git. `pym` reuses a stored result only when the Ruby that runs your project and the Ruby that runs `pym` are the ones it stored the result with, so results stored on your computer don't hold on a CI machine with another system or Ruby. Each CI job gets the file from the job before it instead, through your CI provider's cache.

On GitHub Actions, restore the file before the step that runs `pym verify`, and save it after:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```yaml
- name: Restore the stored results of pym
  id: restore-pym-results
  uses: actions/cache/restore@v6
  with:
    path: reports/pym-incremental.json
    key: pym-${{ runner.os }}-${{ github.run_id }}
    restore-keys: |
      pym-${{ runner.os }}-

# The step that runs pym verify, after the steps that set up Ruby and your bundle

- name: Save the stored results of pym
  if: always()
  uses: actions/cache/save@v6
  with:
    path: reports/pym-incremental.json
    key: ${{ steps.restore-pym-results.outputs.cache-primary-key }}
```
<!-- SPDX-SnippetEnd -->

Two choices in these steps matter:

- **A new key for each run.** GitHub never changes a cache once it saves it. With `github.run_id` in the key, the save step saves the new results under a new key, and through `restore-keys` the restore step finds results saved under a key that starts with `pym-` and the runner's system. On a branch, it finds the results saved on that branch, or else those saved on the default branch.
- **Saving whether or not the job fails.** When `pym` pulls the [andon](../reference/glossary.md#andon) cord, it exits with status 1, and the job fails. The single `actions/cache` step saves a cache only when the job succeeds, so with it, you'd lose the results of every verification that pulls the cord. The separate save step, with `if: always()`, saves them.

If a signal, such as Ctrl-C, stops `pym` during a verification, `pym` stores the results of the red rabbits that it ran before the signal, within its 30 seconds to clean up, and the next verification reuses them.

On another CI provider, use its cache in the same way: restore `reports/pym-incremental.json` before `pym verify`, and save it afterward, whatever status `pym` exits with. [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md) has the rest of the CI job, and [The stored results](../reference/files.md#the-stored-results) has what else to know about the file.

## Throw away the stored results

`pym` checks only what the results rest on: the files in scope, the Ruby files that your poka-yokes loaded, the options, and the two Rubies. It can't tell when you change a file that a poka-yoke reads without loading it, such as a fixture or a data file, or an environment variable, a database, or a service that your poka-yokes use. It stores the result of a poka-yoke that passes or fails by chance like any other. When you doubt the stored results for any such reason, give [`--force`](../reference/pym-config-kdl.md#force):

```sh
pym verify --force
```

`pym` runs every red rabbit through your poka-yokes, reuses none of the stored results, and stores the new ones:

```text
Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: force is true.
```

Give `--force` on the command line, for the one verification that needs it. With `force #true` in the configuration file, `pym` would never reuse a result.

After you upgrade `pym`, it runs every red rabbit again, since it reuses only the results that the same version of `pym` stored.
