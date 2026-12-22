# How to choose the files `pym` makes red rabbits from

![Pym, the red rabbit, looks through a brass telescope at a scroll on a table. The light from the telescope falls on part of the writing, framed in dashed boxes, and one line of it glows green.](../images/telescope-and-scroll.webp)

This guide shows how to set a [verification](../reference/glossary.md#verification)'s [scope](../reference/glossary.md#scope) when it covers files you don't want verified, or leaves out files you do. You end with [`scope`](../reference/pym-config-kdl.md#scope) patterns in the configuration file, and with `-s` on the command line, that match the files you mean. The patterns' rules and their default are in `scope`'s entry, and the flag is on [the `pym` command's page](../reference/pym-command.md#pym-verify).

The examples start from Acme's shop in [`docs/examples/shop/coupons/`](../examples/shop/coupons/), with two more files. `lib/rates/table.rb` is code that a script generates from Acme's rate sheet, and nobody edits it by hand:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
# frozen_string_literal: true

# Generated from Acme's rate sheet by bin/rates. Don't edit it by hand.
module Rates
  TABLE = { standard: 5_00, express: 15_00 }.freeze
  private_constant(:TABLE)

  # The shipping rate named +name+, in cents.
  def self.for(name) = TABLE[name]
end
```
<!-- SPDX-SnippetEnd -->

`lib/receipts/receipt.text.erb` is an ERB template for a receipt:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```erb
Invoice total: <%= invoice.total %>
```
<!-- SPDX-SnippetEnd -->

## See which files a verification covers

Run `pym verify`, and read the File column of the miss-rate table at the end of the clear-text log. With the default scope, the shop's log ends like this:

```text
-------------------|---------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                   |         % Miss rate |            |           |                    |               |                |                |
File               |  total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
-------------------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files          |  26.39 |       3.64 |         53 |         0 |                  2 |            17 |              0 |              0 |
 rates             | 100.00 |     100.00 |          0 |         0 |                  0 |             6 |              0 |              0 |
  table.rb         | 100.00 |     100.00 |          0 |         0 |                  0 |             6 |              0 |              0 |
 receipts          | 100.00 |     100.00 |          0 |         0 |                  0 |             1 |              0 |              0 |
  receipt.text.erb | 100.00 |     100.00 |          0 |         0 |                  0 |             1 |              0 |              0 |
 coupon.rb         |  44.44 |      11.76 |         15 |         0 |                  2 |            10 |              0 |              0 |
 invoice.rb        |   0.00 |       0.00 |         38 |         0 |                  0 |             0 |              0 |              0 |
-------------------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 26.39%, in the yellow zone.
```

The generated file is in scope, and its six [red rabbits](../reference/glossary.md#red-rabbit) have [no controls](../reference/glossary.md#nocontrols). The template is in scope too: `pym` makes red rabbits from the Ruby in an ERB template's tags, and no [poka-yoke](../reference/glossary.md#poka-yoke) of the shop renders the receipt, so its red rabbit has no controls either. On Windows, `pym` stops with exit status 2 instead, because the template is in the default scope; [Leave ERB templates out on Windows](#leave-erb-templates-out-on-windows) has what to do.

## Write the patterns in the configuration file

Add `scope` to `.config/pym/config.kdl`, with a pattern for each set of files you want and a pattern that starts with `!` for each set you want left out. For the shop, that is every Ruby file and every ERB template in `lib/`, except the generated files:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
test-runner minitest
scope "lib/**/*.rb" "lib/**/*.erb" "!lib/rates/**/*.rb"
```
<!-- SPDX-SnippetEnd -->

Run `pym verify` again. The table has only the files you chose:

```text
-------------------|---------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                   |         % Miss rate |            |           |                    |               |                |                |
File               |  total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
-------------------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files          |  19.70 |       3.64 |         53 |         0 |                  2 |            11 |              0 |              0 |
 receipts          | 100.00 |     100.00 |          0 |         0 |                  0 |             1 |              0 |              0 |
  receipt.text.erb | 100.00 |     100.00 |          0 |         0 |                  0 |             1 |              0 |              0 |
 coupon.rb         |  44.44 |      11.76 |         15 |         0 |                  2 |            10 |              0 |              0 |
 invoice.rb        |   0.00 |       0.00 |         38 |         0 |                  0 |             0 |              0 |              0 |
-------------------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 19.70%, in the green zone.
```

Keep these in mind as you write the patterns:

- `pym` uses your `scope` in place of the whole default, its `!` patterns for test and spec files included. If your patterns reach a folder that holds poka-yokes, add a `!` pattern for them, such as `"!**/test/**/*"`.
- With patterns that end in `.rb` alone, `pym` leaves your ERB templates out. Add a pattern for them, such as `"lib/**/*.erb"` for the shop, unless you run `pym` on Windows.
- `pym` reads the patterns in order. For a `!` pattern, it leaves out the files that it matches among those that the patterns before it matched, and a pattern after it can bring some of them back.
- Write each pattern in quotes. Outside quotes, KDL reads `/*` as the start of a comment, and `pym` stops with status 2:

  ```text
  "scope" in .config/pym/config.kdl has patterns without quotes: lib, *.rb. Write each pattern in quotes, as "lib/**/*.rb": outside quotes, KDL reads /* as the start of a comment.
  ```

Leave a file out of scope when nobody writes its code by hand, as with the generated rates, or when it isn't yours to verify. A file left out takes its misses out of the [miss rate](../reference/glossary.md#miss-rate) too, so don't narrow the scope to hide a miss in code you maintain. [Choose a countermeasure for the miss](answer-a-miss.md) instead, or, for a red rabbit you accept, [grant a deviation permit](grant-a-permit.md).

## Verify a few files from the command line

To verify only the files you're working on, give their patterns with `-s` (or `--scope`). For that verification, `pym` uses the flag's patterns in place of `scope` in the configuration file:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```sh
pym verify -s 'lib/coupon.rb'
```
<!-- SPDX-SnippetEnd -->

For several patterns, separate them with commas, or give `-s` again for each:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```sh
pym verify -s 'lib/coupon.rb,lib/invoice.rb'
pym verify -s 'lib/**/*.rb' -s '!lib/rates/**/*.rb'
```
<!-- SPDX-SnippetEnd -->

A comma inside braces stays part of its pattern, so `-s 'lib/{coupon,invoice}.rb'` matches the same two files.

## Quote the patterns in your shell

In bash, zsh, and other shells like them, put every pattern in single quotes. The shell passes what is inside them as you typed it, so `pym` gets the pattern, and not the files that the shell matches with it. Bash, without its `globstar` option, reads `**` as `*`, and passes `pym` whatever files that matches:

```sh
# Wrong: bash turns the pattern into lib/rates/table.rb before pym runs
pym verify -s lib/**/*.rb
```

In the shop, bash finds one file, the generated one. `pym` makes red rabbits from that file alone, and ends with status 0:

```text
----------|---------------------|------------|-----------|--------------------|---------------|----------------|----------------|
          |         % Miss rate |            |           |                    |               |                |                |
File      |  total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
----------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files | 100.00 |     100.00 |          0 |         0 |                  0 |             6 |              0 |              0 |
 table.rb | 100.00 |     100.00 |          0 |         0 |                  0 |             6 |              0 |              0 |
----------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 100.00%, in the red zone.
```

Other shells match other files: zsh, for one, reads `**` as any number of folders, and passes all three Ruby files as separate words. With quotes, `pym` gets the same pattern in every shell.

On Windows, write each pattern in double quotes, in cmd.exe and in PowerShell alike. Ruby on Windows expands a word with `*`, `?`, `[`, or `{` into the files it matches before `pym` starts, so `pym` reads the words you typed from the command line that Windows keeps for the process. If you start `pym` through `bundle exec` and it stops with status 2, saying that `bundle exec` ran it in a process of its own, write each pattern after an equals sign, as in `--scope="lib/**/*.rb"`, or put the patterns in the configuration file.

## Match a file whose name has a bracket

Brackets in a pattern hold a set of characters, and the pattern matches any one of them in that place. `*` and `?` mean something in a pattern too. To match `[`, `*`, or `?` itself, put it alone between brackets: `[[]` matches a `[`. Say the shop keeps its 2019 price list in `lib/legacy[2019].rb`. Written as it is, the name is a pattern that doesn't match the file:

```sh
# Wrong: [2019] matches one character, a 2, a 0, a 1, or a 9
pym verify -s 'lib/legacy[2019].rb'
```

`pym` doesn't refuse a pattern that matches nothing. Here no file is in scope, so `pym` makes 0 red rabbits, and the verification ends with status 0. The log ends:

```text
----------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files |   n/a |        n/a |          0 |         0 |                  0 |             0 |              0 |              0 |
----------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate n/a: 0 red rabbits detected or missed.
```

Write `[[]` for the bracket, on the command line and in the file alike:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```sh
pym verify -s 'lib/legacy[[]2019].rb'
```
<!-- SPDX-SnippetEnd -->

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
scope "lib/**/*.rb" "lib/**/*.erb" "!lib/rates/**/*.rb" "!lib/legacy[[]2019].rb"
```
<!-- SPDX-SnippetEnd -->

Whenever you change the patterns, check the File column of the next log for the files you meant.

## Leave ERB templates out on Windows

On Windows, `pym` can't make red rabbits from ERB templates, and it stops with exit status 2 before it makes any red rabbit when a template is in scope, the default scope included. For the shop, `pym verify` prints:

```text
pym can't make red rabbits from ERB templates on Windows, and lib/receipts/receipt.text.erb is in scope.
Leave templates out with "!**/*.[eE][rR][bB]" as the last pattern of scope. If your configuration file doesn't set scope, add this line to it:
scope "lib/**/*.rb" "app/**/*.rb" "!**/test/**/*" "!**/spec/**/*" "!**/*_test.rb" "!**/*_spec.rb"
```

End your patterns in `.rb` where you can, as in `"lib/**/*.rb"`. Where a pattern has to match more than Ruby files, add the `!` pattern from the message after it:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
scope "lib/**/*" "!lib/rates/**/*" "!**/*.[eE][rR][bB]"
```
<!-- SPDX-SnippetEnd -->

Each pair of brackets in `[eE][rR][bB]` matches its letter in either case, so `pym` leaves out `.erb` and `.ERB` files alike. On Windows, `pym` then doesn't make your templates' red rabbits, so run `pym` on Linux or macOS for those.
