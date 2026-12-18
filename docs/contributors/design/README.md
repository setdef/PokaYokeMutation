# Design

These pages explain how **Poka-Yoke Mutation** works inside, for whoever changes the code: each part's concepts, how its pieces fit across files, why it is shaped this way, its traps, and what it deliberately doesn't do. What a page may hold, and when it changes, is in [Writing things down](../../../CONTRIBUTING.md#writing-things-down). The architecture decisions that the structure rests on are in [the decision log](../decisions/README.md).

Start with the architecture page, which lists the programs and the stages of a verification and links to the page for each.

- [Architecture](architecture.md): the programs and the lines between them, the pipeline, the project's root, the ports, and the rules for text that reaches a terminal and for the lines on standard error.
- [Loading and isolation](loading-and-isolation.md): the kinds of process, the parse workers, the loader's hook, the isolation adapters, how processes end, the name of the temporary folder, and how a signal stops a verification.
- [Language constructs and their errors](mutators.md): how the error simulator chooses its errors and leaves out sites and equivalent red rabbits.
- [Red rabbit placement](mutant-placement.md): where the instrumenter puts each switch, and why.
- [ERB templates](erb-templates.md): the template instrumenter and the template hooks, which no verification reaches.
- [Coverage analysis](coverage.md): how the green rabbit test finds each red rabbit's controls, and how a red rabbit test gets its time limit and a `Timeout`.
- [Test runners](test-runners.md): the Minitest and RSpec adapters, and the parts of each framework they depend on.
- [Reusing results](reusing-results.md): the `incremental` option.
- [The live HTML log](live-html-log.md): the `open-report` option and its server.
- [The mutation server](mutation-server.md): `pym serve`.
- [The dashboard reporter](dashboard.md): the request that puts a log on the Stryker Dashboard.
- [Packaging](packaging.md): how the platform gems are built and checked.
- [The public surface](public-surface.md): which Ruby names code outside the gem can reach.
