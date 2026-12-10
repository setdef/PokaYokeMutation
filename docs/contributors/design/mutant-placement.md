# Red rabbit placement

The instrumenter puts each red rabbit behind a switch, spliced into the file's original bytes on the lines that the switch's node already holds. What a switch looks like, and which nodes can hold one, is in the doc comments of `PokaYokeMutation::Orchestrator::LanguageConstructs::Instrumenter` and the modules it uses, and the comments in `lib/pym/orchestrator/language_constructs/instrumenter/` give the reason for each kind of node that can't hold a switch.

## The text edit

The error simulator gives each red rabbit as a text edit on the original source: a byte range and the text that replaces it. The log shows exactly that edit, as the red rabbit's `location` and `replacement` in the [mutation testing report schema](https://github.com/stryker-mutator/mutation-testing-elements/tree/master/packages/report-schema), as the other Stryker tools report their mutants.

## The plain red rabbit

A red rabbit's plain red rabbit is the original file with the source of the node that its switch wraps replaced by the red rabbit's text in parentheses, which is exactly what the switch's red rabbit branch runs. The instrumenter parses it to check that the red rabbit is valid Ruby, and the site tests compare what the switch prints with what the plain red rabbit prints. One parse of the whole file for each red rabbit is the cost of the largest files, which is why [the parse workers](loading-and-isolation.md#parse-workers) exist.

## Splicing into the original bytes

Prism parses the file, and the instrumenter splices each switch into the original bytes around the node it wraps, on the lines that node already occupies. When one switch's node encloses another's, the inner switch goes in the outer switch's original branch alone, because only one red rabbit is active at a time; copying the inner switches into every red rabbit branch multiplied the output several times over on the standard library's files.

Formatting the whole file with refract, after putting the switches into its tree, lost. The formatted file loses what lies outside its nodes and moves its lines: in probes, the data after `__END__` and a `# frozen_string_literal: true` comment went, refract raised on a named-capture `=~`, and most lines moved. Splicing leaves every byte outside the switches as it was, so refract formats only the text of a red rabbit that has to go on one line.

## Every line stays where it was

Instrumented source keeps every line of the original on its line, so that `__LINE__`, `caller_locations`, `Method#source_location`, backtraces, and heredocs behave as they do without `pym`. A heredoc's body starts on the line after its opener, so a switch that spread over several lines around an opener would put its line breaks inside the body.

### The red rabbit's text on one line

A node that spans several lines keeps its lines in the original branch, so a red rabbit branch whose text kept its line breaks would push every later line down. So the instrumenter has refract write such a red rabbit's text, and joins it onto one line. The joined line has to mean what the node meant, so the instrumenter parses the file with the joined line in place of the node, has refract write the node found there, and compares the two texts. refract adds parentheses around an endless range each time it writes one, so when the texts differ, the instrumenter compares again with the node's lines parsed in place and written again. Comparing every time cost more than comparing again only after a difference.

A node that holds a line break inside a token, such as a regexp written over several lines, can't join onto one line, so a red rabbit whose every possible switch site holds such a node never gets a switch. In the standard library and common gems, those were under half a percent of red rabbits, nearly all of them `Regex` red rabbits of such regexps.

### The statements of a body

The statements of a body, such as those of a `def`, a block, or a branch of an `if`, can hold a switch: they stand in parentheses where they are and mean there what they mean as a body. A switch goes on the innermost node that can hold one, so the red rabbit that empties a body, whose edit covers its statements, gets its switch on them, and its branch is `nil` on one line.

This order chooses when a switch records its hit. A switch records a hit when its original branch runs, so a switch on a method's statements records the hit when the method runs, and the emptied body is a runtime red rabbit whose controls are the poka-yokes that call the method. A switch on the `def` records the hit when the `def` runs, as the file loads, which makes the red rabbit static, run through every poka-yoke in a fresh process. With the switch on the `def` first, a made-up project of 10 classes turned 40 of its 230 red rabbits static, and its verification took about four times as long. A body that runs as its file loads, such as a block that a class body calls, still records its hit then.

The node around the body comes second: the switch goes there when the red rabbit's text is valid Ruby only without parentheses around the statements, such as a body replaced by a `rescue` clause. These lost:

- **The node around the body first.** It makes each emptied method body static.
- **The statements first only for an edit that covers all of them.** It placed every red rabbit on the same node in a probe of 46 standard library files, and needs a condition that the chosen rule doesn't.
- **A switch on the `def` that records its hit inside the body.** The switch would still choose the body when the `def` runs, as the file loads, so the red rabbit would still need to be active before the load.

The statements of a `begin ... end while` loop can't hold a switch: Ruby runs that `begin` once before it tests the condition, and in parentheses it becomes an ordinary modifier loop. A block that reads `it` or a numbered parameter keeps its emptied body's switch on the call, because Prism gives those implicit parameters the range of the whole block; a switch on the statements would keep the block's arity, so a call with an argument would raise in the plain red rabbit and not under the switch.

## Sites that can't hold a switch

Some nodes can't be wrapped in parentheses where they stand, or change meaning when they are. When a red rabbit's site is one of them, the instrumenter puts the switch on the nearest enclosing node that can hold one, as StrykerJS's mutant placers do, and the red rabbit's text there is that node's source with the edit made.

When no node around the site can hold a switch, as inside `BEGIN { }`, which Ruby allows only at the top level of a file, the red rabbit never gets a switch, and `pym` gives it the status `Ignored`, with a reason that says that no poka-yoke can run with it.

## Traps at sites that hold a switch

At these sites the switch and the plain red rabbit don't run alike, and the design accepts it:

- **Named captures stay declared.** A match such as `/(?<x>\d+)/ =~ s` declares the local `x` when Ruby parses it, so with the match's red rabbit active, `x` is still declared, as `nil`, where the plain red rabbit has none and a read of it raises `NameError`.
- **A local declared under a switch stays declared,** for the same reason, when a red rabbit removes its assignment.
- **A compiler warning appears twice,** because Ruby compiles both branches of a switch. Only standard error differs.
- **A red rabbit that is invalid without a switch stays invalid.** The switch reproduces the plain red rabbit; it doesn't make a broken one work.
