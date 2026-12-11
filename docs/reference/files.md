# The files `pym` reads and writes

![Pym, the red rabbit, holds an oil lamp in a stone cellar and sets clay jars on its shelves, with lidded baskets and a ladder up to a trapdoor behind.](../images/storage-cellar.webp)

This page lists every path that `pym` reads or writes, in the order `pym` reaches them in a [verification](glossary.md#verification). A relative path is relative to the project's root: the folder you run `pym` in.

| Path | `pym` reads it | `pym` writes it |
| - | - | - |
| `.config/pym/config.kdl` | At the start of `pym verify` | When you run `pym init` |
| The files in [scope](glossary.md#scope), and the files of your [poka-yokes](glossary.md#poka-yoke) | During the verification | Never |
| Temporary folders whose names start with `pym-` | During the verification | Makes and deletes them during the verification |
| `reports/pym-incremental.json` | After the [green rabbit test](glossary.md#green-rabbit-test), with `incremental` on | At the end, with `incremental` on |
| `reports/mutation/mutation.json` | Never | At the end, with the `json` reporter |
| `reports/mutation/mutation.html` | Never | At the end, with the `html` reporter |

After a verification of Acme's shop with the `json` and `html` reporters and `incremental` on, the project's root holds these folders and files:

```text
reports
reports/mutation
reports/mutation/mutation.html
reports/mutation/mutation.json
reports/pym-incremental.json
```

## The configuration file

**Path:** `.config/pym/config.kdl` in the project's root, or the file you name with `--config-file`, as in `pym verify --config-file config/pym.kdl`. A file you name has to end in `.kdl`.

**When:** `pym verify` reads one file, before anything else. With none named, it reads `.config/pym/config.kdl`, and uses every option's default when that file doesn't exist. It stops with [exit status 2](pym-command.md#exit-statuses-of-pym-verify), and says how to write the options in KDL, when the file you name ends in `.json`, `.yml`, or `.yaml`, and when `.config/pym/config.kdl` doesn't exist and `stryker.config.json` or `stryker.config.yml` does. `pym` reads a KDL file with the gem ferro-kdl, and stops with exit status 2 when the Ruby that runs `pym` can't load that gem. [The configuration file](pym-config-kdl.md) describes every option.

`pym init` writes `.config/pym/config.kdl` in the project's root, with the test runner and the reporters and no other option. When that file exists already, it stops with exit status 2 and writes nothing.

**Commit it or keep it:** commit it, so that `pym` verifies with the same options for everyone who runs it in the project, and in every CI job.

## The files in scope and your poka-yokes

**Path:** the files that `pym` selects with the patterns of [`scope`](pym-config-kdl.md#scope), and the files of your poka-yokes: those your test runner finds, or those you list in [`minitest.test-files`](pym-config-kdl.md#minitesttest-files) or [`rspec.test-files`](pym-config-kdl.md#rspectest-files).

**When:** `pym` reads them during the verification. It doesn't change them: it writes the code of every [red rabbit](glossary.md#red-rabbit) to a temporary folder, and loads your code from there.

## Temporary folders

**Path:** folders in Ruby's temporary folder: the first of `TMPDIR`, `TMP`, and `TEMP` whose value is a folder Ruby can write to, or else the system's temporary folder. Each folder's name starts with one of these prefixes, followed by a unique suffix:

- `pym-cache-`: one for each verification, with your code and every red rabbit built into it once, each behind a switch.
- `pym-fork-`: where Ruby can fork, one for each process from which `pym` forks the processes that run your poka-yokes. [The processes that run your poka-yokes](processes.md) describes them.
- `pym-run-`: one for each process that `pym` starts fresh rather than forks.
- `pym-report-`: one for each verification with [`open-report`](pym-config-kdl.md#open-report) on, with the [live HTML log](reporters-and-logs.md#the-live-html-log) that the browser opens.

When `pym` splits the red rabbits of a large file among several processes to check that each one parses as Ruby, it also makes, in the same folder, a file whose name starts with `pym-parse-worker` for each of those processes.

**When:** `pym` makes each folder and file when it needs it, and deletes it once it's done with it, at the latest when the verification ends. When a signal, such as Ctrl-C, stops `pym`, it takes up to 30 seconds to delete them. For each folder that it leaves after a signal, and for each `pym-run-` folder that the system refuses to delete, `pym` prints `Left the folder`, the folder's path, and the reason.

**Commit it or keep it:** neither. You can delete a folder that `pym` left.

## The stored results

**Path:** `reports/pym-incremental.json`.

**When:** with [`incremental`](pym-config-kdl.md#incremental) on, `pym` reads the file after the green rabbit test, and reuses each stored result that still holds. With [`force`](pym-config-kdl.md#force) on too, `pym` runs every red rabbit through your poka-yokes again and stores the results anew. Before `pym` runs the first red rabbit through your poka-yokes, it checks that it can write the file inside the project's root, and stops with exit status 2 if it can't. Once the last red rabbit has run, `pym` replaces the whole file at once, so the file is never half written. When a signal stops `pym` while it runs red rabbits through your poka-yokes, it stores the results it has, if it can within 30 seconds. With [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only) on, `pym` neither reads nor writes the file.

`pym` can't use stored results that another version of `pym` stored, or a file it can't read; it runs every red rabbit through your poka-yokes again and replaces the file. [About reusing stored results](../explanation/stored-results.md) says what a stored result rests on.

**Commit it or keep it:** keep it from one CI job to the next, as [How to verify only what changed since the last verification](../how-to/reuse-results.md) shows.

## The logs

**Path:** `reports/mutation/mutation.json`, from the [`json`](reporters-and-logs.md#json) reporter, and `reports/mutation/mutation.html`, from the [`html`](reporters-and-logs.md#html) reporter. Each is a form of the [error-proofing verification log](glossary.md#error-proofing-verification-log).

**When:** after the green rabbit test, before `pym` runs the first red rabbit through your poka-yokes, it checks that each log's path stays inside the project's root and that it can write a log there, and stops with exit status 2 if a symbolic link leads the path outside or if it can't write. For that check, `pym` makes the log's folder and makes and deletes a file in it. At the end of a verification that finishes, `pym` writes each log, and replaces the one it wrote in the last verification. `pym` doesn't write them when the verification ends with exit status 2, when a signal stops it, when [`green-rabbit-test-only`](pym-config-kdl.md#green-rabbit-test-only) is on, or when `pym` doesn't find a poka-yoke in the green rabbit test and [`allow-empty`](pym-config-kdl.md#allow-empty) is on. `pym` makes the `reports/mutation` folder when it doesn't exist.

**Commit it or keep it:** keep each log as a file of the CI job that ran `pym`, as [How to fail your CI build when `pym` pulls the andon cord](../how-to/fail-the-ci-build.md) shows. `pym` writes them anew in each verification.
