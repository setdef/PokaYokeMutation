# Explanation

![Pym, the red rabbit, reads a book in a leather armchair by a fire, feet up on a stool, with a tidy workbench unused behind.](../images/fireside-armchair.webp)

These pages are for reading away from the keyboard. Each page is about one question: why **Poka-Yoke Mutation** works as it does, or how to think about a choice it leaves to you. For the steps and the facts, each links the tutorials, the how-to guides, and the reference.

- [About verifying poka-yokes with red rabbits](why-red-rabbits.md): why verify [poka-yokes](../reference/glossary.md#poka-yoke) that already pass, and why does a [miss rate](../reference/glossary.md#miss-rate) show more than code coverage?
- [About the steps of a verification](inside-a-verification.md): why does `pym` run a [green rabbit test](../reference/glossary.md#green-rabbit-test) first, build every [red rabbit](../reference/glossary.md#red-rabbit) into your code once, each behind a switch, and run each red rabbit only through its [controls](../reference/glossary.md#controls), in a process of its own, with a time limit?
- [About the zones and the andon cord](zones-and-the-andon-cord.md): why does `pym` show each miss rate in a [zone](../reference/glossary.md#zone) but pull the [andon](../reference/glossary.md#andon) cord only when the whole [verification](../reference/glossary.md#verification)'s miss rate is over `andon`, and what answers a pull?
- [About deviation permits](when-to-permit.md): when is accepting a red rabbit the right answer to a [miss](../reference/glossary.md#miss), and why does `pym` still make that red rabbit and list it as [`Ignored`](../reference/glossary.md#ignored)?
- [About reusing stored results](stored-results.md): when is a result stored in an earlier verification still true of your poka-yokes, and why does `pym` run every red rabbit through them again when it can't tell?
- [About Poka-Yoke Mutation's use of the Ubiquitous Language of Lean](lean-words.md): why are Poka-Yoke Mutation's words poka-yoke, red rabbit, and andon cord, where the words of mutation testing are test, mutant, and threshold?
