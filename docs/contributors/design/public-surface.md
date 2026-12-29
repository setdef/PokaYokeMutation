# The public surface

Code outside `pym` can reach three of its Ruby names, and every other name stays out of its reach in every process that `pym` starts. The doc comments in `sig/pym.rbs` and `sig/pym/` say what each public name does, and the comment in `lib/pym/namespace.rb` says how the hook works.

## What is public

What users rely on is the `pym` command, its configuration, and its logs. The gem that people install holds the app and no library, so nobody can `require` `pym`'s Ruby, and it meets other code only in a project process, which loads its runtime beside the project's code. There, and in the app, code outside `pym` can reach three names:

- **`PokaYokeMutation::VERSION`,** which the project's code can read to learn which `pym` runs it.
- **`PokaYokeMutation::Active`,** the holder of the active red rabbit, which every switch calls as `::PokaYokeMutation::Active`. A switch runs inside the project's classes, whose lexical scope never holds the gem's module, so a qualified name from the root is its one way in, and Ruby refuses a qualified name of a private constant.
- **`PokaYokeMutation.main`,** which the app's program calls.

Every other constant of `PokaYokeMutation` is private, so a change to it changes nothing that the changelog has to announce.

## Why only the top level is private

Ruby refuses a qualified name of a private constant wherever the reference is, the gem's methods included, and never refuses a bare name that it resolves through the lexical scope. So privacy goes on the constants of `PokaYokeMutation` itself and nowhere below them. From outside, every path into the gem starts with `PokaYokeMutation::` and a top-level constant, and Ruby stops it there. Inside, code reaches a top-level constant by its bare name and goes on with qualified names, such as `Orchestrator::Isolation`, which work because the constants below the top level are public within their namespaces. Making those private too would break every reference from one namespace into another. A class can still make one of its constants private with `private_constant`.

Every file in `lib` is written in nested form, so its references resolve by bare name; RuboCop's `Style/ClassAndModuleChildren` reports any other form.

## Every process loads the hook first

The `const_added` hook in `namespace.rb` makes each constant private as `PokaYokeMutation` gets it, but Ruby runs a hook only for constants defined after the hook exists. So each program's entry file requires `namespace.rb` before any other file of the gem: `lib/pym.rb`, which the app's program requires, the project process's `project_process.rb`, the parse worker's `parse_worker.rb`, the live HTML log's `live_log_server.rb`, and the sweep of a process group. `PublicNamesTest` starts each of these and checks that only the public names are reachable, so a new kind of process needs a test there, and a new public name needs its symbol in the hook, in that test, and a signature outside `sig/_internal/`.

These lost:

- **A `private_constant` call in each file.** A process loads only the files it uses, often a namespace's files without the one named after it, so the call has to be in every file that can define the constant, kept in step with every change to what each process loads.
- **A require of `namespace.rb` in every file of `lib`.** It would also cover a program that requires an internal file directly, but such a program already relies on something that can change, and each new file would have to remember the require.
- **Every call in one file.** Ruby refuses `private_constant` for a constant that doesn't exist yet, so that file would have to load every file of the gem, where each process loads only what it uses.

## Code built as text

Ruby compiles a `-e` program, or a string given to `RubyVM::InstructionSequence.compile`, at the top level, with no `PokaYokeMutation` around it, so each such program in `lib` opens the namespace before it refers to anything. A hook defined inside the namespace and run in another class, such as the loader's `load_iseq` on `RubyVM::InstructionSequence`, resolves bare names through the lexical scope where it was defined, so it needs nothing more. The tests follow the same rules: a test class sits inside the namespace, and a program that a test hands to another process opens the namespace for each expression that reaches the gem, so that a constant it defines for others to read keeps its name.

## Signatures and documentation

RBS has no visibility for a class, a module, or a constant. So the private signatures live in `sig/_internal/`, at the paths they would have under `sig/`, and what is left in `sig/` is the public surface. Steep reads all of `sig`, so it checks the gem's code against every signature.

The public signatures have to validate alone. `Active`'s type is the interface `_Active`, with only what a switch calls, because the runtime's type for the holder is private, and an interface doesn't define a Ruby constant. The loader's hook calls more on the holder than `_Active` declares, and reads it as the private `Runtime::_Holder`.

RDoc's input is the public signatures alone, so its pages and `rdoc:coverage` cover the public surface. RDoc gives a page to a class that `private_constant` hides when it reads the class's `.rb` file, and ignores `:nodoc:` in an `.rbs` file, so leaving `sig/_internal/` out of its input is the one way. `rake docs:private_constants` checks that each signature sits on the side of `sig/_internal/` that its constant's visibility calls for, because RBS and RDoc go by the folder alone.

## What it doesn't do

- It doesn't stop a programmer who means to reach in: `PokaYokeMutation.const_get` ignores privacy, and a private class can still be reopened in nested form.
- It doesn't make a constant private in a process that requires one of the gem's files before `namespace.rb`.
- Nothing checks a process that `PublicNamesTest` doesn't start.
