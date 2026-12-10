# frozen_string_literal: true

require_relative("../test_helper")
require_relative("doc_snippets")

# The test helper that the how-to for a Rails app shows for Minitest, which
# has the hook that gives each process a database of its own, and the helper
# that the page shows as wrong, which has a `setup` block with the hook's lines in
# place of the hook. The page writes the wrong form with a comment where the
# hook's lines go, so the test builds it from the hook the page shows, and a
# change to either snippet is a change to what the tests run.
class MinitestHook
  PAGE = "how-to/verify-a-rails-app.md"
  HEADING = "With Minitest"
  HOOK = /^(?<indent> *)def before_setup\n(?<body>.*?)^\k<indent>end\n/m
  SETUP = /^setup do\n.*?^end$/m
  LINES = /^ *# The lines of before_setup, without its super\.\n/
  SUPER = /\A\s*super\s*\z/
  private_constant(:PAGE, :HEADING, :HOOK, :LINES, :SETUP, :SUPER)

  def initialize(snippets = DocSnippets.of(PAGE))
    @snippets = snippets
  end

  # The test helper with the hook.
  def right
    @snippets.ruby(HEADING)
  end

  # The test helper with the hook's lines, without its call of `super`, in a
  # `setup` block, in place of the hook.
  def wrong
    hook = HOOK.match(right) || raise(ArgumentError, "The helper has no before_setup.")
    form = @snippets.ruby(HEADING, wrong: true)[SETUP] || raise(ArgumentError, "The wrong form has no setup block.")
    right.sub(HOOK) { block(form, hook[:indent], hook[:body].lines.grep_v(SUPER)) }
  end

  # The block of the wrong form, with the hook's +lines+ where the page has
  # its comment about them, indented as the hook was.
  private def block(form, indent, lines)
    filled = form.sub(LINES) { lines.sum("") { |line| line.delete_prefix(indent) } }
    "#{filled.gsub(/^(?=.)/, indent)}\n"
  end
end
