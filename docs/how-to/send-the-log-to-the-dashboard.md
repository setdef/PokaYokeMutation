# How to send the log to the Stryker Dashboard

![Pym, the red rabbit, pulls a lever on a machine with dials. The machine prints a checklist on a scroll and sends a signal through the air to a dish on a distant rooftop.](../images/transmitter.webp)

This guide shows how to set up the `dashboard` reporter, so that `pym` sends the [error-proofing verification log](../reference/glossary.md#error-proofing-verification-log) of each CI build's [verification](../reference/glossary.md#verification) to the [Stryker Dashboard](https://dashboard.stryker-mutator.io). The dashboard keeps a log for each branch and gives the project a badge for its README, which [Add the badge to your README](#add-the-badge-to-your-readme) shows how to add. The guide starts from a project on GitHub whose CI job runs `pym verify`, as [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md) shows, and from a GitHub account. The examples use Acme's shop, `github.com/acme/shop`, on GitHub Actions.

## Get an API key

Sign in to the dashboard with your GitHub account, enable the dashboard for the repository, and copy the API key that the dashboard shows. Stryker Mutator's page [Stryker dashboard](https://stryker-mutator.io/docs/General/dashboard/) has the dashboard's steps. The dashboard takes projects on `github.com` only.

## Give the key to the CI job

Store the key as a secret of your CI provider, and give it to the step that runs `pym verify` in the environment variable `STRYKER_DASHBOARD_API_KEY`. On GitHub Actions, add the key as a secret of the repository, then add an `env` entry to the step:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```yaml
      # The step of your job that runs the verification.
      - run: pym verify
        env:
          STRYKER_DASHBOARD_API_KEY: ${{ secrets.STRYKER_DASHBOARD_API_KEY }}
```
<!-- SPDX-SnippetEnd -->

`pym` reads the key from that variable alone: it has no flag for the key, and the configuration file has no option for it, so the key stays out of process listings and out of the files you commit. `pym` takes the variable out of the environment of every process that runs your [poka-yokes](../reference/glossary.md#poka-yoke), so a poka-yoke can't read the key or print it.

## Add the reporter

Add `dashboard` to [`reporters`](../reference/pym-config-kdl.md#reporters) in `.config/pym/config.kdl`. `pym` uses the reporters that you list there in place of the default ones (`clear-text`, `progress`, and `html`), so list every reporter you use:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
reporters clear-text progress html dashboard
```
<!-- SPDX-SnippetEnd -->

## Name the project and the version

The dashboard keeps each log under a project, such as `github.com/acme/shop`, and a version, such as a branch's name. When the dashboard receives a log under a version that already has one, it keeps only the one it received last.

On GitHub Actions, Travis CI, and CircleCI, `pym` takes both from the environment variables that the CI provider sets, so you set neither. On GitHub Actions, the project is `github.com/` followed by the repository's owner and name, and the version is the branch's name, the tag's name, or `PR-` and the number of a pull request, such as `PR-12`.

On any other CI provider, set the project in the configuration file, where it is the same for every build:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
dashboard {
    project "github.com/acme/shop"
}
```
<!-- SPDX-SnippetEnd -->

Then give the version for each build on the command line, from the variable in which your CI provider gives the branch's name. Here `$BRANCH` stands for that variable:

```sh
pym verify --dashboard.version "$BRANCH"
```

Don't set `dashboard.version` in the file: `pym` would then send every build's log under the same version, and the dashboard would keep only the last.

Where `pym` has no project or no version, it doesn't send the log, and it finishes the verification as it would without the reporter. Outside Travis CI, CircleCI, and GitHub Actions, with neither option set, `pym verify` prints:

```text
pym didn't send the log to the dashboard: dashboard.project, dashboard.version, or both have no value, and pym isn't running in Travis CI, CircleCI, or GitHub Actions, which give them.
```

`pym` prints that line at the `info` level, so with [`log-level`](../reference/pym-config-kdl.md#log-level) set to `warn` or higher, it prints nothing about the log it didn't send.

### Several logs for one version

When one repository has several parts, and you run a verification for each part, give each part a module, so that the dashboard keeps each part's log apart under the same version:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
dashboard {
    module "billing"
}
```
<!-- SPDX-SnippetEnd -->

## Choose what to send

With `dashboard.report-type`, you choose which of two things `pym` sends:

| `report-type` | What `pym` sends | What the dashboard shows |
| - | - | - |
| `full` (the default) | The whole log, with the code of every file that `pym` made [red rabbits](../reference/glossary.md#red-rabbit) from and the text of your poka-yoke files | The log and the badge |
| `mutationScore` | The mutation score alone, which is 100 minus the [miss rate](../reference/glossary.md#miss-rate) | The badge alone |

Send the mutation score alone when the project's code mustn't leave your CI:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
dashboard {
    report-type mutationScore
}
```
<!-- SPDX-SnippetEnd -->

## Add the badge to your README

The dashboard's settings page for the repository has the badge's Markdown in five styles: `flat`, `flat-square`, `plastic`, `for-the-badge`, and `social`. Copy the Markdown of the style you want into your project's `README.md`. For Acme's shop and the version `main`, the `flat` style is:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```markdown
[![Mutation testing badge](https://img.shields.io/endpoint?style=flat&url=https%3A%2F%2Fbadge-api.stryker-mutator.io%2Fgithub.com%2Facme%2Fshop%2Fmain)](https://dashboard.stryker-mutator.io/reports/github.com/acme/shop/main)
```
<!-- SPDX-SnippetEnd -->

The badge shows the mutation score, which is 100 minus the [miss rate](../reference/glossary.md#miss-rate), of the log that the dashboard keeps under the project and the version at the end of its address. To show a log from your builds, give the badge a version that `pym` sends logs under. On GitHub Actions, that is the name of a branch or a tag. A verification of a push to `main` sends its log under `main`, so the badge for `main` shows the log that the push's build sent last. A verification of a pull request sends its log under `PR-12`, so it leaves the badge for `main` as it was. On any other CI provider, the version is the value that you give `--dashboard.version`, and the badge's address ends with that value.

## Check the build's output

Before it sends the log, `pym` prints a line that starts with `Sending the log to the dashboard: PUT` and gives the address, the size of the log in bytes, and the time limit of 180 seconds. The address holds `/api/reports/`, the project, and the version, such as `/api/reports/github.com/acme/shop/PR-12`.

When the dashboard accepts the log, `pym` prints `Log available at:` and the address of the log on the dashboard. It prints that line at the `info` level too.

When `pym` can't send the log, or the dashboard answers with an error, `pym` prints `pym couldn't send the log to the dashboard.` and the reason. For example, a step without the key prints:

```text
pym couldn't send the log to the dashboard. The STRYKER_DASHBOARD_API_KEY environment variable has no API key, or the key holds a control character, such as a line break, or a character outside ASCII.
```

> **Warning:** `pym` exits with the same status whether or not it sent the log. The build passes or fails on the miss rate and [`andon`](../reference/glossary.md#andon), so a build can pass with no log on the dashboard. Read the step's output after you set the reporter up, and after you change the key.

See [the `dashboard` reporter](../reference/reporters-and-logs.md#dashboard) for the request `pym` sends, and [The configuration file](../reference/pym-config-kdl.md#dashboardproject) for each `dashboard.*` option, including [`dashboard.base-url`](../reference/pym-config-kdl.md#dashboardbase-url) for a dashboard at another address.
