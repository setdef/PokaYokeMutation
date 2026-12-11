# How to choose the poka-yokes `pym` runs

![Pym, the red rabbit, throws a lever that sets a railway switch where the track divides three ways: toward a sign with a check mark, toward a sign with a star, and into a wooden buffer stop.](../images/three-way-switch.webp)

This guide shows you what to do when `pym` can't choose a test runner, chooses the wrong one, or doesn't find your [poka-yokes](../reference/glossary.md#poka-yoke). It ends with [`test-runner`](../reference/pym-config-kdl.md#test-runner) set in `.config/pym/config.kdl`, with [`minitest.test-files`](../reference/pym-config-kdl.md#minitesttest-files) or [`rspec.test-files`](../reference/pym-config-kdl.md#rspectest-files) beside it where you need them, and with the poka-yokes you meant accepting your unchanged code in the [green rabbit test](../reference/glossary.md#green-rabbit-test).

`pym` runs [red rabbits](../reference/glossary.md#red-rabbit) only through the poka-yokes that one test runner finds: `minitest` or `rspec`. The examples use Acme's shop, a Ruby library whose `lib/invoice.rb` defines `Invoice`. Its poka-yokes are in `test/invoice_test.rb` for Minitest and in `spec/invoice_spec.rb` for RSpec. The releases of Minitest and rspec-core that `pym` runs are on [Supported Rubies, test runners, and systems](../reference/supported-rubies-and-systems.md).

## Choose the test runner

Without `test-runner`, `pym` chooses `minitest` for a project with a `test/` folder and `rspec` for a project with a `spec/` folder. For a project with both folders, or neither, it ends the [verification](../reference/glossary.md#verification) with [status 2](../reference/pym-command.md#exit-statuses-of-pym-verify) before it makes any red rabbit. For Acme's shop, with both, the first sentence that `pym verify` prints is:

```text
pym can't tell which test runner to use, because the project has both a test/ and a spec/ folder.
```

For a project with neither folder, the sentence ends with "neither a test/ nor a spec/ folder" instead.

Name the test runner in `.config/pym/config.kdl`:

```kdl
test-runner rspec
```

To use the other test runner for one verification, give `--test-runner`, whose value takes the place of the file's:

```sh
pym verify --test-runner minitest
```

## Verify the poka-yokes of an RSpec project

With `test-runner rspec`, or a `spec/` folder and no `test/` folder, RSpec loads the spec files that the `rspec` command loads when you name none, with the options in `.rspec`, `.rspec-local`, `~/.rspec`, and `SPEC_OPTS`, as the `rspec` command reads them. So when `.rspec` has `--require spec_helper`, RSpec loads `spec/spec_helper.rb` under `pym` too.

To use only some of the spec files, list them as file patterns in `rspec.test-files`:

```kdl
test-runner rspec
rspec {
    test-files "spec/models/**/*_spec.rb"
}
```

Give each pattern a file name, not a folder. With `--rspec.test-files spec`, `pym` ends the verification with status 2, and the second line it prints starts:

```text
LoadError: cannot load such file --
```

## Verify a project with both test runners

In each verification, `pym` runs red rabbits through the poka-yokes of one test runner. A red rabbit that only the other test runner's poka-yokes would reject is a [miss](../reference/glossary.md#miss) in that verification, so verify once with each test runner:

```sh
pym verify --test-runner minitest
pym verify --test-runner rspec
```

`pym` writes the logs of both verifications to the same files under `reports/mutation/`, so the second verification's logs replace the first's. To keep the first verification's logs, copy them elsewhere before you start the second. [The files `pym` reads and writes](../reference/files.md#the-logs) lists each path.

## Point the test runner at poka-yokes in other files

`minitest` loads `test/test_helper.rb` first, where it exists, and then the files that match `test/**/test_*.rb` and `test/**/*_test.rb`, with `lib/`, `test/`, and the project's root on Ruby's load path. It doesn't load any other helper, such as `spec/spec_helper.rb`, so a file of poka-yokes that needs one has to require it. When your poka-yokes are in other files, list them in `minitest.test-files`, or for RSpec in `rspec.test-files`.

Minitest's spec style is one such case. A project whose poka-yokes use `describe` and `it` from `minitest/autorun`, in `spec/invoice_spec.rb`, has a `spec/` folder and no `test/` folder, so `pym` chooses `rspec`. When the project's bundle doesn't have RSpec, `pym` ends the verification with status 2:

```text
The project's poka-yokes failed to load, so pym can't run red rabbits through them. Loading them raised:
LoadError: cannot load such file -- rspec/core
```

With `test-runner minitest` alone, `minitest` looks in `test/` and finds nothing there, and `pym` ends the verification with status 2 again. The first sentence `pym` prints is:

```text
pym didn't find a poka-yoke in the green rabbit test, so it has none to run red rabbits through.
```

Name the test runner and the files together:

```kdl
test-runner minitest
minitest {
    test-files "spec/**/*_spec.rb"
}
```

Write each pattern in quotes or as a raw string. To give the patterns for one verification, use the flags, quoted for your shell as [How to choose the files `pym` makes red rabbits from](choose-the-files.md) shows:

```sh
pym verify --test-runner minitest --minitest.test-files 'spec/**/*_spec.rb'
```

## Check which poka-yokes `pym` found

Run the green rabbit test alone, which takes as long as your poka-yokes take to run once:

```sh
pym verify --green-rabbit-test-only
```

With [`green-rabbit-test-only`](../reference/pym-config-kdl.md#green-rabbit-test-only), `pym` ends the verification before it runs a red rabbit through your poka-yokes. A full verification shows the same poka-yokes, with what each rejected.

The line that starts "In the green rabbit test" gives the number of poka-yokes that accepted your unchanged code. The clear-text log then lists each file of poka-yokes and each poka-yoke in it. For the shop whose poka-yokes use Minitest's spec style, with the configuration file that "Point the test runner at poka-yokes in other files" ends with, the list in a full verification's log starts:

```text
All poka-yokes/invoice_spec.rb
  ✓ test_0001_adds each price times its quantity for the subtotal (rejected 7)
  ~ test_0002_has a subtotal of zero without items (control of 3)
  ✓ test_0003_gives no discount a cent below the threshold (rejected 5)
  ✓ test_0004_takes ten percent of the subtotal as the discount (rejected 4)
```

Compare the number and the list with the poka-yokes you meant. When a file or a poka-yoke you expected isn't there, check the patterns against the file's path from the project's root. [Reporters and their logs](../reference/reporters-and-logs.md#clear-text) gives the meaning of each mark in the list. When `pym` doesn't find a poka-yoke, or a poka-yoke rejects your unchanged code (a [false alarm](../reference/glossary.md#false-alarm)), see [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md).
