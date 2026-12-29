# ERB templates

Three parts put red rabbits into an ERB template: the instrumentation's template file, `Orchestrator::Instrumentation::TemplateFile`, which reads a template, makes its red rabbits, and gives it to the cache; the template instrumenter in the orchestrator, `lib/pym/orchestrator/language_constructs/instrumenter/template/`; and the template hooks in the project process, `lib/pym/project_process/runtime/templates/`, which give an engine the instrumented template. Their doc comments say what each class does, and [ADR 0013](../decisions/0013-red-rabbits-are-compiled-into-the-code-once-and-switched-on-at-run-time.md) records why a template's switches go into its text and are switched on at run time.

## Herb on each system

`Instrumentation::TEMPLATES` gives what a template in scope gets on the system that runs the orchestrator. Outside Windows, `Instrumentation::HerbTemplates` loads Herb at the first template and gives each template to `Instrumentation::Templates` with the Herb adapter of the parser of tags, `Instrumentation::HerbTags`. On Windows, where Herb doesn't install and pym's app is built without it ([#165](https://github.com/setdef/PokaYokeMutation/issues/165)), `Instrumentation::TemplateRefusal` stops the verification before any file is read, for a template that the default scope selects as for one that a pattern of the user's selects. The tests give `Instrumentation` a stand-in for Herb, or tags that they write by hand, so the parts run on every system.

The choice goes by the system, and these lost:

- **Requiring Herb and refusing templates on a `LoadError`.** On Linux or macOS a Herb that doesn't load is a fault of the gem, which `pym` reports as a bug, where a refusal would have `pym` tell the user that templates can't be verified there. On Windows `pym` can say why it refuses: Herb doesn't install there. The app's Gemfile lists Herb for every platform but Windows, so the two change together when Herb installs on Windows.
- **Leaving out, with a warning, the templates that only the default scope selects, on Windows.** `pym` would then verify different files on each system with the same configuration, and give a miss rate on Windows that leaves out the views without a stop.
- **Loading Herb as the instrumentation starts.** It adds about 24 ms to every verification, and one with no template in scope has no use for it.

## Terms

- **Code tag:** a tag whose Ruby runs when the template renders, such as `<% if paid %>` or `<%= total %>`. A comment tag, `<%#`, and a literal `<%%` hold no code.
- **Parser of tags:** what finds a template's code tags and comment tags, and gives each as a byte range of the template's text (`Instrumentation::_TagParser`).
- **The template's Ruby:** a text of the template's size in which each code tag's Ruby sits at its offset, a `;` sits in the first byte of each tag's closing, and a space stands for every other byte but CR and LF.
- **Engine:** what compiles a template into Ruby, such as Erubi, ActionView's subclass of Erubi, Herb's engine, and stdlib `ERB`.
- **Instrumented template:** the template's text with a switch for each red rabbit inside the Ruby of a tag.

## The input

The template instrumenter takes the template's text, the byte range of each code tag's Ruby, and the byte range of each comment tag's comment, from its `#`, each in order (`Template::Tags`). That is all the rest of the work needs of the template's syntax, so the parser of tags sits in front of this input, and nothing after it depends on which parser that is. The tests of the template instrumenter write the ranges by hand.

## The parser of tags

Herb finds a template's tags, as [#165](https://github.com/setdef/PokaYokeMutation/issues/165) decided. `HerbTags` calls `Herb.parse` once and reads each ERB node's opening and content tokens: a code tag's content is its Ruby, a comment tag's content starts after the `#` that Herb's opening holds, and a tag whose opening starts with `<%%` is a literal. Its options are:

- **`html: false, analyze: false`.** Herb reads the ERB tags alone, as Erubi and stdlib `ERB` do, and every ERB node is then a child of the document.
- **`timeout: 0`,** which turns Herb's time limit off. With a limit, which tags Herb finds, and so which red rabbits a verification makes, would depend on the computer's speed.
- **`max_errors: nil`,** which takes away Herb's cap of 25 errors, past which Herb records none.

For each template where Herb reports an error, `pym` names the template in a warning and doesn't make red rabbits from it, as for a template whose Ruby Prism can't parse. With `analyze: false`, Herb doesn't report `RubyParseError` or the errors of a control-flow construct split across tags, which Prism judges through the template's Ruby instead. A NUL byte gets the same warning before Herb runs, because Herb reads its input as a C string and stops at the NUL without an error.

These lost:

- **Herb's defaults, with every error but `RubyParseError` and the control-flow errors making the template unreadable.** Herb then reports an element that opens in a partial and closes in its layout, which is ordinary, and `pym` wouldn't make red rabbits from those templates.
- **Herb's defaults, with its HTML errors ignored too.** It keeps a list of Herb's HTML error classes that drifts with each Herb release.
- **`Herb.lex` for the ranges, beside `Herb.parse` for the errors.** It reads the same tags twice; #165 records that the ERB tags of `Herb.parse`'s tree matched `Herb.lex`'s tokens in 53 templates.
- **`Herb.lex` alone.** It doesn't report errors, so an unclosed tag passes without a word.

`HerbTags` takes the `Herb` module as an argument. `Testing::TagParserContract` holds it to the same tags with a stand-in that gives Herb's answers, which runs on every system, and with the real Herb on every system but Windows, so every system reaches every line of the adapter without an exclusion from coverage. Tests of the real Herb alone lost, because the adapter's lines would go uncovered on Windows, where Herb doesn't install.

## The template's Ruby

The template's Ruby keeps each tag's Ruby at its offset and every line break in place, so a Prism node of it has the template's offsets and lines, the error simulator runs on it as on a Ruby file, and each red rabbit's offsets are offsets in the template. Prism parses it as a partial script, because a layout's `yield` is a syntax error in a whole one, and an engine's code runs inside a method. The `;` ends each tag's Ruby, as an engine ends it; without it, `<% a %><% b %>` would read as `a b`. A tag's Ruby can be any part of a construct whose other parts lie in other tags, so only the whole template's Ruby parses.

A red rabbit's location is counted in the template's text, not its Ruby: a character of several bytes outside the tags becomes as many spaces in the template's Ruby, so a column counted there could differ.

## Permit comments

A permit comment in a template is a Ruby comment in a code tag or a comment tag's comment, and `pym` reads both as it reads a Ruby file's comments, from the list that `Template::Source#comments` gives `ErrorSimulator::ParsedFile`. A comment tag's bytes are spaces in the template's Ruby, so Prism never sees its comment, and its text comes from the parser of tags' range instead. A comment in a code tag runs, in the template's Ruby, to the end of its line, past the `;` that ends the tag's Ruby and the spaces of its closing, so its text stops at the end of its tag's Ruby; without that, a permit's reason would end with ` ;`.

The next line of a `next-line` permit comes from the template's Ruby, as a Ruby file's does: the next line that holds code. A line of text, and a line whose tags are comment tags or literals, holds only spaces there, so the next line that holds code is the next line of the template that holds a code tag's Ruby. A line whose one code tag holds only a comment doesn't count, as a line with only a comment doesn't in a Ruby file.

## A template whose Ruby Prism can't parse

`pym` doesn't make red rabbits from such a template, names it and Prism's first error in a warning (`Instrumentation::UnparsableTemplate`), and goes on with the other files, where a Ruby file that Prism can't parse stops the verification. The template still goes to the cache, with its text as its instrumented template, so `Instrumentation::Result` gives every template to the cache alike, and an engine renders the same text either way.

## Where a switch goes

Each switch lies inside the Ruby of one tag. An engine copies each tag's Ruby into its code by itself, with the template's text between tags, so a switch around a node that spans tags would need that text in both of its branches. So the template instrumenter tells the instrumenter which nodes lie in one tag, and a red rabbit whose innermost node that can hold a switch spans tags never gets a switch, and is `Ignored`. A node outside one tag has every node around it outside too, so moving out past it would gain nothing.

The switch reads the active red rabbit at run time, in the method that the engine compiles, as a Ruby file's switch does, so a red rabbit takes effect whether the engine compiled the template before a fork or after it.

### What an engine reads in a tag

An engine reads a tag by what follows its opening and what its Ruby holds, so an edit there can change what it compiles:

| An edit that | How Erubi reads it | What the instrumented template holds |
| - | - | - |
| starts with `-`, `=`, `#`, or `%` right after `<%` | Another kind of tag, or text | A switch, which opens with a parenthesis wherever it starts |
| holds `%>` | The tag ends there | No switch: the red rabbit is `Ignored` |
| holds a line break | Every later line moves down | The red rabbit's text on one line, as in a Ruby file |

`Erubi::CaptureBlockEngine` compiles `<%= code %>` to `_buf <<= code`, so an output tag's Ruby has to be one expression, which a parenthesized switch is. ActionView compiles an output tag that ends with `do |form|` without parentheses around it; a switch never wraps such a call, whose block spans tags.

## How an engine gets the instrumented template

A template compiles at its first render, in the process that renders it, through whichever engine the project uses, and no engine loads a template through `load_iseq`, so the loader's hook never sees one. The orchestrator writes each template's text and its instrumented template to the cache, and the hooks give an engine the instrumented template in place of the text:

| Where the hook goes | What it gets |
| - | - |
| ActionView's handler for `.erb`, wrapped when it is registered | The template's path and the file's bytes |
| `Tilt::Template#read_template_file` | The path that Tilt was given, and the text it read |
| `ERB.new`, `Erubi::Engine.new`, and `Herb::Engine.new` | The text, and for Erubi and Herb the `:filename` option when the caller gives one |

### A path chooses the template

A hook that gets a path serves that template's instrumented template, and only for the text that the orchestrator instrumented, so a template edited since renders its new text. A hook that gets only a text compares it with every template's text, and a text that two templates share gets neither's instrumented template: serving either would make the poka-yokes that render one controls of the other's red rabbits.

A library that has the path is asked first. Tilt reads a file and hands the same string to its engine, and ActionView's handler sees the template before ActionView copies its text for its engine, so a string that a hook got with a path, and that matched nothing there, gets nothing later without one either. Otherwise a copy of a template that no pattern selects, rendered through Tilt, would get the instrumented template of the template it copies.

A library can read a file in four ways that give an engine different bytes: binary, text mode on Windows, which turns each CRLF into LF, with `"bom|utf-8"`, which drops a byte order mark, or both. Each gets the instrumented template read the same way, and a text that is one template's bytes as they are counts as that template's before any other template's bytes read another way.

### When the hooks go in

Each hook goes into its library once the library has loaded, and none loads a library. A library that loaded before the runtime is hooked when the hooks are installed, and one that loads later as it defines the hooked method, through a `method_added` in front of `Module`'s, so the hook is in place before the library's class body ends, and before a template in a constant's value can compile. That `method_added` runs for every method that any class defines in such a process.

The hook on an engine is a `new` on its class, not a prepend on its `initialize`, because Tilt reads the parameters of `ERB#initialize` to choose how it calls `ERB.new`, and a prepend would have to repeat ERB's parameters exactly, for each version of ERB.

### A template that renders without its switches

A template that renders through an engine that no hook reaches, or that a hook can't tell from another, runs without its switches, so its red rabbits would have no controls while the poka-yokes pass. Every engine runs a template's code through `eval` or one of its kin, under the template's path when it was given one, so the evaluation watch hears it ([Code that the project evaluates](loading-and-isolation.md#code-that-the-project-evaluates)). Code compiled under the path of a template whose instrumented template holds a switch, and which holds none itself, came from the template's text, and the loading check fails the green rabbit test with a separate error, whose advice is to render the template through a library that a hook reaches, or give its engine the path.

## Options that lost

These chose among ways inside the design that [ADR 0013](../decisions/0013-red-rabbits-are-compiled-into-the-code-once-and-switched-on-at-run-time.md) records:

- **A switch around a node that spans tags,** with the text between the tags in both branches. That text isn't part of the template's Ruby, and the branch would hold it twice, once as the engine's output and once inside Ruby.
- **Moving a switch out past a node that spans tags,** to the next node around it. Every node around such a node spans tags too, so it would add a second walk up the tree and give no red rabbit a switch.
- **Writing `%>` in a red rabbit's text another way,** such as `%\>` in a regexp. It changes the source of the literal, which a poka-yoke can read, and needs a rule for each kind of literal.
- **Locations counted in the template's Ruby.** Its columns differ from the template's after a character of several bytes outside the tags.
- **The parser of tags inside the template instrumenter.** A change of parser would change every class that reads its output, and byte ranges are what every parser gives.
- **An option or an environment variable that turns templates on** while the instrumentation can't find their tags. A user could turn on a path that doesn't work end to end, where only code that passes `Instrumentation` the argument can reach it.
- **Instrumenting the template's Ruby and giving the engine that.** An engine takes the template's text, with the text between its tags, so the switches go into that text, at the offsets where they go into the template's Ruby.
- **A prepend on `File.read`.** It reached `ERB.new(File.read(path))` and `Pathname#read`, missed `File.open(path, &:read)` and `IO.read`, and gave every other reader of the file, a poka-yoke that reads it included, the instrumented template.
- **A subclass of ActionView's `FileSystemResolver`, or a prepend on `Template::Sources::File#to_s` or on `Template#source`.** Each served ActionView the instrumented template, but each depends on a private method, an internal class, or an undocumented method, where the handler for `.erb` is ActionView's public API.
- **Reading the template's text from its file in the project process.** A template edited after the orchestrator read it would get an instrumented template made from other text, where the cache holds the text that the orchestrator instrumented.
- **Hooking a library at the next file that Ruby loads, or once the test helper has loaded.** A template that compiles between the library's load and that moment, as one in a constant's value does, renders its text.
- **A TracePoint on the end of each class body,** to hook a library as its class closes. It would run at the end of every class and module body of the process, and stay on in every process whose libraries don't all load. This was reasoned, not probed.

## Traps

- **A template's text isn't Ruby.** Count lines and columns in the text. Ruby's lexer stops at a NUL, a Ctrl-D, or a Ctrl-Z byte, so the orchestrator counts lines without lexing.
- **The template's Ruby needs the syntax of a partial script,** in the orchestrator and in the parse workers alike, so `Instrumentation::Pools` keeps a pool of parse workers for templates beside the one for Ruby files.
- **A heredoc whose body lies outside its tag doesn't parse,** and neither does Erubi's code for such a template.
- **A library changes the text before its engine sees it.** ActionView takes out an `<%# encoding: %>` tag and transcodes the text, so only its handler sees the file's bytes.
- **A hook's files load in every project process,** so none of them may require a library that defines a constant a project could define too. The handler for ActionView requires `delegate`, so it loads only when ActionView, which requires `delegate` itself, registers a handler.
- **A hook's parameters are part of what a library sees,** as Tilt's reading of `ERB#initialize` shows.
- **With `html: false`, Herb closes a tag at `%%>` without an error,** where Erubi and stdlib `ERB` read `%%>` as text inside the tag and the template doesn't compile at all. `pym` makes red rabbits from the Ruby before the `%%>`, and the template's text after it, Ruby included, counts as text.
- **`HerbStandIn` gives the answers of the Herb that the app locks.** When the app takes a new Herb, record the stand-in's answers again from it, or the contract holds the adapter to an older Herb on Windows alone.

## What it doesn't do

- The template instrumenter doesn't find a template's tags or read its file, and no part learns which engine renders a template.
- It doesn't serve a template that a Ractor other than the main one renders, or notice one.
- It doesn't notice a template that an engine without a hook compiles and evaluates under another file name, as `ERB::Compiler` with no file name does.
- It doesn't tell a copy of a template that no pattern selects from the template it copies, when a library gives an engine the text alone, as `ERB.new(File.read(path))` does.
- It doesn't simulate errors in a template's text outside its tags.
- Its tests don't render through Herb, which has no gem for Windows.
- It doesn't make red rabbits from templates on Windows.
