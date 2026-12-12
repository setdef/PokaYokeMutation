# Language constructs and their errors

The [error simulator](../glossary.md#error-simulator) chooses which errors `pym` simulates in each language construct. The errors of each construct, and the sites each skips, are in the doc comments of `lib/pym/orchestrator/language_constructs/error_simulator/constructs/`, and the comments there give the reason for each departure from StrykerJS. Where each red rabbit's switch goes is in [Red rabbit placement](mutant-placement.md).

Every rule here serves one aim: each miss should be worth a countermeasure. A red rabbit that the poka-yokes falsely accept shows that no poka-yoke would catch a mistake at its site, and its reader then implements or strengthens a poka-yoke, or removes the code. People who meet misses they can't act on learn to ignore the log, so the error simulator leaves out errors whose misses would show nothing.

## Names

Each Stryker tool reports the same names, so a log from `pym` reads like one from StrykerJS and the Stryker Dashboard can compare them. A construct whose errors match a Stryker mutator's takes the name as StrykerJS spells it in the `mutatorName` it reports. The other sources don't fit: the shared supported-mutators page uses titles with spaces and per-pair names that no tool reports, Stryker.NET reports one name and accepts another in its configuration, and Stryker4s spells `Regex` as `RegularExpression`.

A construct that no Stryker tool mutates follows the organization's naming rule from [stryker-handbook#11](https://github.com/stryker-mutator/stryker-handbook/issues/11): named for the construct, language-neutral, singular, and ending in Operator, Literal, Expression, Statement, or Declaration. `NullLiteral`, `NumberLiteral`, `RangeOperator`, and `SymbolLiteral` are the four such names. Every name is letters only, because StrykerJS's grammar for disabling mutators, which deviation permit comments follow, accepts only letters, commas, and spaces in its list. The swap of the operands of `<=>` sits under `EqualityOperator`, because the same thread merged the proposed "Compare Operator" group into it.

Where the sources disagree on the pairs, the errors follow StrykerJS's code, because the name is StrykerJS's: someone who knows what StrykerJS's `EqualityOperator` makes finds the same pairs here. An edit covers the whole node it changes, as StrykerJS's edits do, so the log's `replacement` reads as code by itself: `a + b` becomes `a - b`, not `-`.

## The fallback

`CallExpression`'s errors make a red rabbit of a call only where no other construct's errors make a live one on the call or anywhere inside it: its receiver, its arguments, or its block. StrykerJS keeps its call removal under the same condition, and Stryker.NET drops a block's removal when another mutant lies inside it. A red rabbit inside already shows whether any poka-yoke checks that code, so removing the call would add a second miss that shows the same thing, at the cost of another red rabbit test. Without the rule, `CallExpression` makes more than twice as many red rabbits.

Only live red rabbits count, because an ignored one runs through no poka-yoke and shows nothing: with `StringLiteral` permitted, `notify("Saved")` keeps its removal.

A `SymbolLiteral` red rabbit in the call's argument list, a block argument such as `&:save` included, is the exception: `before_save :normalize` gets both the renamed symbol and the removal (`ErrorSimulator::COMPANIONS`). A symbol there is the name of what the call works on, and a wrong one often makes the call raise when it runs: on ActiveRecord 8.1, `validates :pym_was_here, presence: true` and `before_save :pym_was_here` raise `NoMethodError` on the next save, where removing either call saves. So a missed rename shows that no poka-yoke runs the code, and a missed removal, beside a rejected rename, shows that poka-yokes run it and none checks what the call does. A changed string or number in the arguments still leaves the call running, and its miss already shows what the removal's would. These lost:

- **Only a symbol that is itself an argument.** `before_save :normalize, if: :draft?` would lose its removal to the key and the value of `if:`, which are names of the same kind.
- **Every symbol inside the call.** A symbol in a block, as in `included do ... end`, is a name that the block's code uses, and a call's block holds other statements whose red rabbits already show whether the call runs.

## The filler for `nil`

`NullLiteral` replaces `nil` with `"pym was here!"`, the filler of `StringLiteral`, wherever `nil` is written. Ruby's `nil` is an object that answers `to_s`, `to_a`, and `nil?`, so the reason that no Stryker tool changes `null` doesn't hold for it. These replacements lost, on [#84](https://github.com/setdef/PokaYokeMutation/issues/84)'s probes of Ruby 4.0 and of the `nil` literals in this repository and three Rails applications:

- **`false`.** Wherever code only tests truth (`if x`, `x || d`, `||=`), the red rabbit behaves as the original, so no poka-yoke can reject it. At `&.`, `to_a`, or `to_i` it raises at its first use, which checks the code and not the poka-yokes.
- **`true`.** It reverses every test of truth, so a miss at one repeats what `ConditionalExpression` already shows at the code that reads the value.
- **A value of the kind the site needs.** Ruby gives no type at parse time to choose it, and Stryker.NET's counterpart asks Roslyn's semantic model.
- **Removing `nil`.** `return nil` and `return` give the same value, and `x = nil` in a parameter list raises `ArgumentError` at every call.
- **Only a `nil` that is compared or matched.** Between 0.6% and 1.3% of the literals read are, and it leaves every other `nil` unchanged.

Of the fillers, `"pym was here!"` raises at the fewest sites. `""`, `[]`, and `{}` behave as `nil` at more, in `blank?`, `to_s`, `to_a`, and ActiveModel's cast of `""` to `nil`. ActiveModel casts `"pym was here!"` to `nil` for a datetime attribute too, so the red rabbit at `where(deleted_at: nil)` keeps the query's meaning, and a miss there asks for no countermeasure.

## Regular expressions

The `Regex` errors are those of level 1 of [Weapon regeX](https://github.com/stryker-mutator/weapon-regex), which StrykerJS and Stryker4s run, with Ruby's string anchors `\A`, `\z`, and `\Z` added to anchor removal, and one error from level 2: a line anchor becomes a string anchor. In Ruby, `^` and `$` match at every line, so a pattern that validates input with them accepts a string with a newline in it, and a miss of `^` to `\A` shows that no poka-yoke sends one. A negation goes both ways, as Stryker.NET's does.

Weapon regeX has no Ruby version, so the error simulator applies the same edits to the tree that the [regexp_parser](https://github.com/ammar/regexp_parser) gem gives, and relies on `to_s` giving the pattern back. A `Regex` red rabbit is the one kind with a `description`, as Stryker.NET and Stryker4s fill it, and it says only what changed in the pattern.

## Constructs left without errors

| Construct | Why |
| - | - |
| `UpdateOperator`, `ArrowFunction` | Ruby has no `++` or `--`, and a block or lambda always has a body of statements, which `BlockStatement` empties. |
| Stryker.NET's C# and .NET mutators | The methods that matter in Ruby are in `MethodExpression`. |
| `defined?`, and the parts of a `case`/`in` pattern other than its alternatives, its ranges, and the match `x in P` | No Stryker tool mutates them. Stryker.NET's pattern mutators swap `or` and `and` patterns, negate an `is` pattern, and change a relational pattern's operator. Ruby has no `and` or `not` pattern, so `ConditionalExpression` drops an alternative of `A \| B` and makes `x in P` `true` and `false`, and `RangeOperator` changes the dots of a range in a pattern. |

## Permits and defaults

The `permit` option and the `# pym permit` comment follow StrykerJS's `mutator.excludedMutations` and `// Stryker disable`, so that someone who knows StrykerJS writes the same thing. A name in `permit` that isn't a language construct's stops the verification, as Stryker.NET and Stryker4s stop theirs, because StrykerJS's silent acceptance leaves a misspelled name's errors running. A name in the option matches with its letter case, and a name in a comment without regard to it, as StrykerJS matches each.

Every construct's errors are on when nothing is configured, as every StrykerJS and Stryker4s mutator is. The error simulator leaves out the errors whose misses wouldn't be worth acting on, so there is no second list of constructs that are off by default. Stryker.NET's mutation levels, which trade errors for time, have no counterpart, because StrykerJS, whose option names `pym` takes, has no levels.

No site is left out by default: a call to a logger gets the same red rabbits as any other call, and so does code between SimpleCov's `# :nocov:` markers. StrykerJS ships only an Angular ignorer, a maintainer wrote in [stryker-js#1174](https://github.com/stryker-mutator/stryker-js/issues/1174) that an unchecked log statement shouldn't be swept under a rug, and only Stryker.NET honors a coverage exclusion. A project that doesn't want a red rabbit grants a deviation permit.

## Sites that get no red rabbit

At each of these sites, the listed constructs' errors never make a red rabbit; every other construct's errors still make theirs. The comments in `sites.rb`, `script_guard.rb`, `defined_name.rb`, and each construct's file give the details.

| Site | Which errors leave it, and why |
| - | - |
| A receiverless `require`, `require_relative`, `load`, or `autoload`, and `autoload` on a module: its arguments, its removal, and the call as a condition | Every construct's. A changed path loads another file or raises `LoadError`, and a removed one raises `NameError` or changes nothing. Each such red rabbit is static, so it would cost a fresh process and every poka-yoke. StrykerJS's string-literal mutator skips `require()`'s argument the same way. |
| The removal of `private`, `protected`, `public`, `module_function`, `private_constant`, `public_constant`, `private_class_method`, or `public_class_method` | `CallExpression`'s. No Stryker tool changes visibility, and only a poka-yoke that expects `NoMethodError` would reject it. |
| A symbol at a call that runs as the file loads and has to find a method or constant of that name: an argument of the calls in the row above, of `undef_method`, or of `remove_method`, the old name in `alias` or `alias_method`, and a name in `undef` | `SymbolLiteral`'s. Any other name raises `NameError` as the file loads, so the red rabbit shows only whether the file loads. Where the file loads before the poka-yokes start, it gets `RuntimeError`, which is never a miss and asks for no countermeasure, at the cost of a fresh process. Elsewhere, such as in a method, a call raises only when a poka-yoke runs it, so its names keep their red rabbits. `DefinedName` looks only at where the call stands, so a call under an `if` in a class body, or in a block that runs while a file loads, such as ActiveSupport's `included do`, keeps its names' red rabbits too, and their renames raise while that file loads. `defined_name.rb` holds the list. |
| `freeze`, and the `-` or `+` before a string literal | `CallExpression`'s, `MethodExpression`'s, and `UnaryOperator`'s. Only a poka-yoke that expects `FrozenError` would reject it, so it would be missed on every frozen constant. |
| A condition or an operand of a logical operator that holds `__FILE__ == $0` or `__FILE__ != $0`, and everything inside it | Every construct's, because such a red rabbit runs the file's script code inside the poka-yokes' process. The body that the condition guards gets its red rabbits. |
| A receiverless `sig` with a block, and everything inside it | Every construct's. It is a [Sorbet](https://sorbet.org) type signature, the counterpart of the type annotations that StrykerJS never changes. |

### Where the script guard's rule lives

The walk leaves out a condition that holds the script guard, with everything inside it, in `sites.rb`, where it already leaves out a `require`'s arguments and a `sig` block, so a construct's errors are never asked about a node there, and a construct added later keeps the rule without code for it. Nearly every construct's errors can make a red rabbit inside such a condition, such as an emptied block or an emptied array, and a rule kept in each construct is one that the next construct forgets, with nothing in its tests to show it. Four constructs, `EqualityOperator`, `ConditionalExpression`, `LogicalOperator`, and `BooleanLiteral`, still decide the nodes whose edit lies outside a condition, such as the keyword of an `unless`, which the walk's rule doesn't reach. Two other ways lost:

- **Making each red rabbit inside the condition and marking it `Ignored`.** The log would list red rabbits that run through no poka-yoke, for code that the reference says gets none.
- **Dropping each candidate inside the condition after every construct has made its edits.** It asks every construct about every node of the condition to throw the answers away.

## Equivalent red rabbits

An [equivalent red rabbit](../glossary.md#equivalent-red-rabbit) behaves like the original for every input, so no poka-yoke can reject it, and its miss wastes its reader's time. No Stryker tool detects them in general, and neither does `pym`. The walk leaves out those that the source text alone proves equivalent: an edit that gives the original file, the second of two edits that give the same file, and the ones whose equivalence the syntax shows, which each construct's doc comment lists. A deviation permit covers the rest.

A red rabbit whose equivalence depends on a value's class or range at run time is made: `x > 0` and `x >= 1` agree for an `Integer` and differ for `0.5`, and leaving such a red rabbit out would hide every real mistake it stands for.

### The same file from two edits

Two edits with different ranges and replacements can give one file: in `x = 11`, taking out either `1`, or replacing `11` with `1`, all give `x = 1`. So whether two red rabbits give the same file can't be read from their edits as the constructs make them. `Original` reads it from each edit's change instead: the one edit that gives the same file and keeps the most bytes of the original at its start, then at its end. A file has exactly one change, so two edits give the same file exactly when their changes are equal, and an edit gives the original file exactly when it has no change. Finding the change never builds the file, so its cost follows the edit's length, not the file's, which on the largest files measured cut the time to tell candidates apart from about 25 seconds to under a tenth of a second. These lost:

- **Comparing edits as the constructs make them.** It keeps both edits that take out a `1` of `x = 11`, which changes which red rabbits a verification makes, and their IDs.
- **Trimming what the replacement shares with the bytes it replaces.** Taking out either `1` of `11` is trimmed already and still differs in its range, so the trimmed edit needs the change's slide anyway.
- **A hash of the file, updated by each edit.** Two files would share a 64-bit hash far more often than a SHA-256 digest, and checking each match would build the files again.
