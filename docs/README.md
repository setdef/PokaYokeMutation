# Poka-Yoke Mutation documentation

![Pym, the red rabbit, runs along a conveyor belt, under an inspection lamp and into a brass gauge. Past the gauge, a gate blocks the belt, and a red lamp flashes on top of it.](images/inspection-line.webp)

These pages document **Poka-Yoke Mutation** and its command, `pym`. `pym` verifies your [poka-yokes](reference/glossary.md#poka-yoke), your automated tests: it makes [red rabbits](reference/glossary.md#red-rabbit), each your code with one known [defect](reference/glossary.md#defect), runs each one through your poka-yokes, and reports each one that they [miss](reference/glossary.md#miss).

## Where to start

- **If you are new to Poka-Yoke Mutation,** start with the tutorial [Find the defects your poka-yokes miss](tutorials/find-what-your-poka-yokes-miss.md). In it, you install `pym`, verify the poka-yokes of an example shop, read the log in a terminal and in a browser, strengthen the poka-yokes until the [miss rate](reference/glossary.md#miss-rate) is in the green [zone](reference/glossary.md#zone), and see `pym` pull the [andon](reference/glossary.md#andon) cord. You need Ruby, Bundler, Git, and a terminal for it, and no knowledge of Lean manufacturing or of mutation testing.
- **If you have used a Stryker Mutator tool,** start with [Poka-Yoke Mutation for those coming from Stryker Mutator](reference/coming-from-stryker-mutator.md), which lists each term, status, option, and file you know beside its counterpart in Poka-Yoke Mutation.
- **If `pym verify` ended with exit status 2,** go to [How to fix a verification that ends with status 2](how-to/fix-a-verification-that-cant-finish.md), which has what to do for each cause.

## The four kinds of page

The pages are of four kinds, each written for one need. A page of one kind links the pages of the others for the rest.

| Section | What its pages hold | Read them when |
| - | - | - |
| [Tutorials](tutorials/README.md) | Lessons that you follow in order, on an example shop: a first [verification](reference/glossary.md#verification), every kind of miss, a Rails app, a miss rate kept down over many commits, and red rabbits in your editor | You want to learn `pym` by using it |
| [How-to guides](how-to/README.md) | Steps from a situation in your own project to a result, such as a CI build that fails when `pym` pulls the andon cord | You have a task or a problem in front of you |
| [Reference](reference/README.md) | The facts about `pym`: its commands and options, the language constructs and the permit comments, the statuses and miss rates, the logs, the files, the processes, and the Rubies and systems it supports | You need a fact while you work |
| [Explanation](explanation/README.md) | Why `pym` works as it does, and how to think about the choices it leaves to you | You want to understand, away from the keyboard |

The [Glossary](reference/glossary.md) defines each term that `pym` prints and that these pages use, with where the term comes from. Each page links a term to its definition at the term's first use.

## Getting help

Ask on the [Poka-Yoke Mutation forum](https://forum.setdef.com/c/pym/16), for questions and for problems alike. Say what you ran, what `pym` printed, the version that `pym --version` prints, your Ruby version, and your operating system. When `pym` stops because of a bug, it prints a bug report; [A bug in `pym`](how-to/fix-a-verification-that-cant-finish.md#a-bug-in-pym) has what to post with it.

Report a security vulnerability privately, as [SECURITY.md](../SECURITY.md) says, never on the forum.

## Reporting a mistake in these pages

When a page says something that `pym` doesn't do, or a command or an example on a page doesn't run as the page shows, post on the [forum](https://forum.setdef.com/c/pym/16). Name the page, quote the sentence or the example, and say what `pym` did instead.
