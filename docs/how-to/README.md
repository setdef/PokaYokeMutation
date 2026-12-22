# How-to guides

![Pym, the red rabbit, stands on a stool and lifts a wrench off a wooden tool board, where a dark outline shows its place beside a hammer, pliers, calipers, a saw, and an oil can.](../images/shadow-board.webp)

Each guide starts from a situation in your own project and takes you to a result, with the choices you make on the way. The guides assume that you can run `pym verify`, read its log, and edit `.config/pym/config.kdl`, as [Find the defects your poka-yokes miss](../tutorials/find-what-your-poka-yokes-miss.md) teaches, and each says at its start where it begins. The guides are grouped by when you need them.

## Setting up

- [How to install Poka-Yoke Mutation](install-pym.md): install `pym` for a Ruby project that has a bundle, and check that it runs your [poka-yokes](../reference/glossary.md#poka-yoke) on the project's Ruby.
- [How to upgrade Poka-Yoke Mutation](upgrade-pym.md): install a later release of **Poka-Yoke Mutation**, and check your configuration file and stored results against it.
- [How to verify the poka-yokes of a Rails app](verify-a-rails-app.md): verify a Rails app's code, with a database for each process that runs your poka-yokes.
- [How to give each process its own database, port, or files](keep-processes-apart.md): keep poka-yokes that pass alone from failing for each other when `pym` runs several processes at once.

## Choosing what to verify

- [How to choose the files `pym` makes red rabbits from](choose-the-files.md): set the [scope](../reference/glossary.md#scope) of a [verification](../reference/glossary.md#verification) with file patterns, in the configuration file and on the command line.
- [How to choose the poka-yokes `pym` runs](choose-the-poka-yokes.md): set the test runner and the files of poka-yokes when `pym` can't choose them, chooses the wrong ones, or finds none.

## Reading and answering a verification

- [How to choose a countermeasure for a miss](answer-a-miss.md): read a [miss](../reference/glossary.md#miss) in the log, and answer it with its [countermeasure](../reference/glossary.md#countermeasure): remove the code, implement a poka-yoke, or strengthen one.
- [How to grant a deviation permit for red rabbits](grant-a-permit.md): accept a [red rabbit](../reference/glossary.md#red-rabbit) that your poka-yokes miss, with a [deviation permit](../reference/glossary.md#deviation-permit): a comment with your reason, or the `permit` option.
- [How to watch a verification as it runs](watch-a-verification-live.md): open the live HTML log in a browser, and read each red rabbit's status as it gets one.

## Speed and time limits

- [How to make a verification take less time](speed-up-a-verification.md): read where a verification's time goes, and cut it with a narrower scope, more processes, stored results, or faster poka-yokes.
- [How to reuse the results of the last verification](reuse-results.md): turn on `incremental`, keep the stored results between CI runs, and throw them away with `force`.
- [How to set the time limits for red rabbits and the green rabbit test](set-time-limits.md): set the time limits for a slow machine, when red rabbits get [`Timeout`](../reference/glossary.md#timeout) or the [green rabbit test](../reference/glossary.md#green-rabbit-test) runs past its limit.

## CI and other tools

- [How to fail your CI build when `pym` pulls the andon cord](fail-the-ci-build.md): run `pym verify` in a CI job that fails when `pym` pulls the [andon](../reference/glossary.md#andon) cord, keeps the logs, and tells a miss from a broken job.
- [How to send the log to the Stryker Dashboard](send-the-log-to-the-dashboard.md): send each CI build's log to the Stryker Dashboard with the `dashboard` reporter.
- [How to see red rabbits in your editor](see-red-rabbits-in-an-editor.md): set up Stryker Mutator's extension for Visual Studio Code to start `pym serve stdio`.

## Fixing a verification

- [How to fix a verification that ends with status 2](fix-a-verification-that-cant-finish.md): find the cause when `pym verify` ends with exit status 2, and fix it, or report a bug in `pym`.
- [How to deal with red rabbits with `RuntimeError` or `CompileError`](fix-red-rabbits-with-errors.md): find the cause of red rabbits with [`RuntimeError`](../reference/glossary.md#runtimeerror) or [`CompileError`](../reference/glossary.md#compileerror), which count in neither [miss rate](../reference/glossary.md#miss-rate).
