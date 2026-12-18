# Architecture decisions

Each file in this folder records one architecture decision: a choice that the structure of **Poka-Yoke Mutation** rests on, and that would take a rewrite of a large part of the code to undo. A record gives the problem, the options weighed, the reasons for the choice, and what it costs. How the chosen design works is in [the design documents](../design/README.md).

The records follow [MADR](https://adr.github.io/madr/) 4.0.0. A record's status is `proposed` until the code does what it says, and `accepted` from then on. A record that stops being true is replaced by a new record with the next number and deleted, so every record here is current. Numbers are never reused.

The project's architect alone plans, writes, numbers, and keeps every record in this log. Anyone else may suggest an architecture decision to the architect, who weighs it. Only the architect gives a record its number, so no two records take the same one.

| Number | Decision | Status |
| - | - | - |
| [0012](0012-every-red-rabbit-test-runs-in-a-clean-process.md) | Every red rabbit test runs in a clean process. | accepted |
| [0013](0013-red-rabbits-are-compiled-into-the-code-once-and-switched-on-at-run-time.md) | Red rabbits are compiled into the code once and switched on at run time. | accepted |
| [0014](0014-the-orchestrator-ships-as-a-fledge-app-inside-platform-gems.md) | The orchestrator ships as a Fledge app inside platform gems. | accepted |
| [0015](0015-each-red-rabbit-test-runs-in-a-clean-process-unless-the-user-asks-for-reuse.md) | Each red rabbit test runs in a clean process unless the user asks for reuse. | proposed |
