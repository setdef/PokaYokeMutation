# How to fail your CI build when `pym` pulls the andon cord

![Pym, the red rabbit, dashes across a factory floor, past a conveyor and a machine, and pulls a cord that sets off a flashing red beacon.](../images/andon-cord.webp)

This guide shows how to add a CI job that runs a [verification](../reference/glossary.md#verification) of your [poka-yokes](../reference/glossary.md#poka-yoke) on every push, fails the build when `pym` pulls the [andon](../reference/glossary.md#andon) cord, and keeps the [error-proofing verification log](../reference/glossary.md#error-proofing-verification-log) for whoever answers the failed build. It starts from a project whose CI already runs its poka-yokes, with `pym` installed where you work and a configuration file in `.config/pym/config.kdl`. The example job is for GitHub Actions; the last section says what changes for another CI service.

`pym` ends with an exit status, and the job acts on three of them:

| Status | What happened | What the job does |
| - | - | - |
| 0 | `pym` finished the verification, and didn't pull the andon cord. | Passes. |
| 1 | `pym` finished the verification, and pulled the andon cord: the [miss rate](../reference/glossary.md#miss-rate) is over `andon`. | Fails, as a miss for the team to answer. |
| 2 | `pym` couldn't finish the verification. | Fails, as a broken job to fix. |

[Exit statuses of `pym verify`](../reference/pym-command.md#exit-statuses-of-pym-verify) lists every status and each cause of status 2.

## Set `andon`

`pym` pulls the andon cord only when you set [`andon`](../reference/pym-config-kdl.md#andon), the miss rate over which it pulls. Without it, `pym` ends every verification it finishes with status 0, and the CI job can't fail on a miss. Set it in `.config/pym/config.kdl`:

```kdl
// .config/pym/config.kdl
andon 25
```

A miss rate of exactly 25% doesn't pull the cord, and any miss rate over 25% does. The value is a team's decision about how many misses it accepts, which [About the zones and the andon cord](../explanation/zones-and-the-andon-cord.md) discusses.

To have `pym` pull the cord in CI alone, leave the file as it is and give the flag on the job's command line instead: `pym verify --andon 25`. `pym` uses a flag's value in place of the option's value in the file, as [`pym verify`](../reference/pym-command.md#pym-verify) describes.

Check the value where you work before you push it. Run `pym verify`, and read the last line on standard error. When the miss rate is over `andon`, `pym` writes the line that the job's log will show, and `echo $?` prints `1`. For example, from a verification of [Acme's shop with coupons](../examples/shop/coupons/) with `andon` set to 20:

```text
Andon cord pulled: the miss rate, 21.57%, is over 20% (andon).
```

When the miss rate is at or below `andon`, `pym` doesn't write that line, and the status is 0.

## Add the job

Add a workflow file to your repository, such as `.github/workflows/poka-yokes.yml`:

```yaml
name: Verify the poka-yokes

on: [push, pull_request]

jobs:
  verify:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
      - uses: ruby/setup-ruby@145243922b4465b78e04dd66294782c7de45901f # v1.345.0
        with:
          bundler-cache: true
      # Install pym here, with the steps of "How to install Poka-Yoke Mutation".
      - name: Verify the poka-yokes with red rabbits
        run: |
          set +e
          pym verify
          status=$?
          case $status in
            0) ;;
            1) echo "::error::pym pulled the andon cord: the miss rate is over andon. Answer each miss in the log." ;;
            2) echo "::error::pym couldn't finish the verification. The job is broken, not the poka-yokes: read pym's message in this step." ;;
            *) echo "::error::pym stopped with status $status before it finished the verification." ;;
          esac
          exit $status
      - name: Keep the error-proofing verification log
        if: always()
        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        with:
          name: error-proofing-verification-log
          path: reports/mutation/
```

Each step does one thing:

- **`actions/checkout` and `ruby/setup-ruby`** check out the commit and install your project's Ruby and bundle, as your CI's job for the poka-yokes already does. Install `pym` after them, as [How to install Poka-Yoke Mutation](install-pym.md) shows, so that it finds that Ruby and bundle.
- **The `run` step** starts one verification. `set +e` keeps the shell running the step after `pym` exits with a status other than 0, so that the step can read that status. For status 1 and for status 2, the step writes an `::error::` line with the kind of failure, so that whoever answers the failed build can tell a miss from a broken job, then exits with `pym`'s status, which fails the job for any status but 0.
- **`actions/upload-artifact`** keeps `reports/mutation/` as the job's files. With `if: always()`, GitHub Actions runs it after a failed step too, which is when the log matters most. With the default [reporters](../reference/pym-config-kdl.md#reporters), the folder holds `mutation.html`, the HTML log; add `json` to `reporters` for `mutation.json` as well. [Reporters and their logs](../reference/reporters-and-logs.md) describes each.

Don't pipe `pym`'s output into a program that stops reading early, such as `head`: `pym` then ends with status 141 before it finishes the verification.

## Run the green rabbit test alone on a branch

When a full verification takes too long for every push, run it on your main branch, and end it after the [green rabbit test](../reference/glossary.md#green-rabbit-test) on the others. With [`green-rabbit-test-only`](../reference/pym-config-kdl.md#green-rabbit-test-only), `pym` runs your poka-yokes once, reports each [red rabbit](../reference/glossary.md#red-rabbit) with [no controls](../reference/glossary.md#nocontrols), and gives a [minimum miss rate](../reference/statuses-counts-and-miss-rates.md#minimum-miss-rate). A full verification of the same code can't give a lower one.

In the job's `run` step, put these lines in place of `pym verify` and the line after it, with your main branch's name for `main`:

```sh
if [ "$GITHUB_REF" = refs/heads/main ]; then
  pym verify
else
  pym verify --green-rabbit-test-only
fi
status=$?
```

`pym` compares both with the same `andon`, and the step handles each exit status as before:

- **Status 1:** the minimum miss rate is over `andon`, so a full verification would pull the cord too. For Acme's shop with `andon` set to 10, the line is:

  ```text
  Andon cord pulled: the miss rate, at least 17.65%, is over 10% (andon).
  ```

- **Status 0:** the miss rate isn't over `andon` so far. That isn't a pass: your poka-yokes can still falsely accept red rabbits that haven't run through them, and only the full verification shows how many.

On a branch, `pym` doesn't write the HTML log, so the job has no log to keep. The clear-text log, in the output of the `run` step, lists each red rabbit with no controls.

To have `pym` pull the cord on a branch for any red rabbit with no controls, whatever `andon` is in the configuration file, add `--andon 0` there: `pym verify --green-rabbit-test-only --andon 0`.

## Answer a failed build

Open the failed build's log, and read the last lines of the step that runs `pym`.

- **The andon cord was pulled (status 1).** The miss rate is over `andon`. Download the job's `error-proofing-verification-log`, open `mutation.html`, and answer each [miss](../reference/glossary.md#miss) with a [countermeasure](../reference/glossary.md#countermeasure), as [How to choose a countermeasure for a miss](answer-a-miss.md) shows. Push the countermeasures; the next build's miss rate shows whether they were enough.
- **The verification couldn't finish (status 2).** The verification has no miss rate, so nothing is known about your poka-yokes yet. `pym` wrote the cause in the step's log. Fix the job or the project, as [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md) shows for each kind of cause.

## In another CI service

The step that runs `pym` is a bash script. In a CI service that runs a step in bash and fails the build when the step exits with a status other than 0, it works as written, and the service prints each `::error::` line as it is. Keep `reports/mutation/` with the service's setting for a job's files, often called artifacts, and set it to keep them when the job fails.

## Related tasks

- [How to verify only what changed since the last verification](reuse-results.md) keeps stored results between CI builds, so that each build takes less time.
- [How to send the log to the Stryker Dashboard](send-the-log-to-the-dashboard.md) sends each CI build's log to the Stryker Dashboard.
- [Pulling the andon cord](../reference/statuses-counts-and-miss-rates.md#pulling-the-andon-cord) has the rule for when `pym` pulls the andon cord.
