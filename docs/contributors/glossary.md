# Contributor glossary

This page defines the terms that the code, its tests, and the design documents use for parts of **Poka-Yoke Mutation** that users never name. The terms that users meet are in the [Glossary](../reference/glossary.md), and every term here uses them. A term marked provisional is the current candidate, to be confirmed when the code is renamed.

## Coverage analysis

Finding, in the [green rabbit test](../reference/glossary.md#green-rabbit-test), which [poka-yokes](../reference/glossary.md#poka-yoke) run the code that each [red rabbit](../reference/glossary.md#red-rabbit) changes: each red rabbit's [controls](../reference/glossary.md#controls). [Coverage](design/coverage.md) describes how. Stryker Mutator uses the same term.

## Equivalent red rabbit

A [red rabbit](../reference/glossary.md#red-rabbit) whose change leaves the code's behavior the same for every input, so that no [poka-yoke](../reference/glossary.md#poka-yoke) can reject it. `pym` leaves out the ones that the source text alone shows are equivalent, and makes the rest, which a developer exempts with a [deviation permit](../reference/glossary.md#deviation-permit). [Equivalent red rabbits](design/mutators.md#equivalent-red-rabbits) describes which and why. Stryker Mutator calls it an equivalent mutant.

## Error simulator

The part of `pym` that simulates [errors](../reference/glossary.md#error): it puts into your code, on purpose, the [defect](../reference/glossary.md#defect) that a person or an agent could put there by accident, and the result is a [red rabbit](../reference/glossary.md#red-rabbit). It holds the errors to simulate in each [language construct](../reference/glossary.md#language-construct), and applies each change they describe to the code. Stryker Mutator calls its counterpart a mutator.

## `ArrayDeclarationErrors` (provisional)

The part of the error simulator specialized for one language construct, here array declarations: the errors to simulate in that language construct, and the change each makes. Each such part is named for its language construct and ends in `Errors`, as in `LogicalOperatorErrors`. It doesn't simulate anything by itself: the error simulator applies the changes it describes. Stryker Mutator calls each such part a mutator too, such as `ArrayDeclarationMutator`.

## The errors `pym` simulates (provisional)

The set of every part such as `ArrayDeclarationErrors`: all the errors that the error simulator can simulate, by language construct.
