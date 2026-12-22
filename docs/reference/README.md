# Reference

![Pym, the red rabbit, looks through the cards in a drawer of a tall wooden card catalog, under a brass lamp.](../images/card-catalog.webp)

These pages describe `pym`, the command of **Poka-Yoke Mutation**, for looking up a fact while you work. They come in this order: what you type and configure, what `pym` makes from your code, what it reports, what it reads and writes, how it runs your [poka-yokes](glossary.md#poka-yoke), and where it runs. The Glossary and the page for readers who know Stryker Mutator come last.

- [The `pym` command](pym-command.md): each command of `pym`, its flags, its exit statuses, and the environment variables `pym` reads.
- [The configuration file](pym-config-kdl.md): `.config/pym/config.kdl`, and each option's type, default, flag, and what `pym` does with it.
- [Language constructs](language-constructs.md): each [language construct](glossary.md#language-construct) in which `pym` simulates [errors](glossary.md#error), the changes it makes there, and what it leaves alone.
- [Deviation permit comments](deviation-permit-comments.md): the grammar of `# pym permit` and `# pym end permit`, the comments with which you grant a [deviation permit](glossary.md#deviation-permit).
- [Statuses, counts, and miss rates](statuses-counts-and-miss-rates.md): how each [red rabbit](glossary.md#red-rabbit) gets its status, how `pym` counts the statuses, the two [miss rates](glossary.md#miss-rate), the [zones](glossary.md#zone), and when `pym` pulls the [andon](glossary.md#andon) cord.
- [Reporters and their logs](reporters-and-logs.md): what each reporter writes, with samples, and the live HTML log, the log level, color, and the bug report.
- [The files `pym` reads and writes](files.md): each path that `pym` reads or writes, when, and whether to commit the file or keep it between CI runs.
- [The processes that run your poka-yokes](processes.md): the processes that `pym` starts on each system, what `PYM_WORKER` holds in each, and how `concurrency` counts them.
- [Supported Rubies, test runners, and systems](supported-rubies-and-systems.md): the Rubies, test runners, and systems that `pym` supports, what it does with others, and the problems known on Ruby 3.3 and 3.4.
- [Glossary](glossary.md): each term that `pym` prints and that the documentation uses, its definition, and where it comes from.
- [Poka-Yoke Mutation for those coming from Stryker Mutator](coming-from-stryker-mutator.md): each term, status, option, and file of a Stryker Mutator tool beside its counterpart in `pym`.
