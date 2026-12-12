# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../support/child_run")
require_relative("../support/doc_snippets")
require_relative("../support/editor_extension")
require_relative("../support/example_copy")
require_relative("../support/locked_gems")
require_relative("../support/page_change")
require_relative("../support/served_client")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "json"

# Follows the tutorial "See red rabbits while you write poka-yokes" in a copy
# of docs/examples/shop/editor. No editor runs here: the test starts `pym`
# with the words of the page's settings, talks to it as EditorExtension
# does, and compares what the page says the editor shows with what the
# extension makes of `pym`'s answers, before and after the page's change to
# the poka-yokes.
class SeeRedRabbitsWhileYouWriteTest < Minitest::Test
  include WholeRuns

  PAGE = "tutorials/see-red-rabbits-while-you-write.md"
  EXAMPLE = "shop/editor"
  FILE = "lib/invoice.rb"
  # The settings that the page writes. The test starts the `pym` of this
  # working copy in place of a learner's path.
  SETTINGS = %w[strykerMutator.server.path strykerMutator.server.args].freeze
  # What the page says the editor shows, each fact by the words around it.
  SAYS = {
    discovered: /the (\d+) red rabbits that `pym` would make/,
    passed: /, (\d+) red rabbits are marked as passed/,
    failed: /two are marked as failed: an `([^`]+)`, at the line of `late_fee`, and a `([^`]+)`/,
    message: /the message of the first, `([^`]+)`/,
    passed_after: /all (\d+) red rabbits are marked as passed/,
    killed_by: /lists `([^`]+)` under "Killed by tests"/,
  }.freeze
  private_constant(:PAGE, :EXAMPLE, :FILE, :SETTINGS, :SAYS)

  def test_the_first_section_shows_the_shops_files_and_what_its_commands_print
    shown = ExampleCopy.open(EXAMPLE) { |copy| first_section(copy) }

    assert_empty(shown.reject { |held, text| held.include?(text) })
  end

  def test_the_editor_shows_what_the_page_says
    seen = ExampleCopy.open(EXAMPLE) do |copy|
      serve(copy.root, environment(copy)) { |extension| session(extension, copy.root) }
    end

    assert_equal(said, seen)
  end

  private def environment(copy)
    command_environment(copy.folder, copy.bundle_environment)
  end

  # Each part of a file that the first section shows, with the file, and each
  # output it shows, with what its commands printed.
  private def first_section(copy)
    printed = ""
    page.blocks("Start from the editor folder").flat_map do |language, code|
      case language
      when "ruby" then copy.parts(code)
      when "sh" then (printed = copy.bundle_output(code, environment(copy))) && []
      else [[printed, code]]
      end
    end
  end

  private def serve(root, environment, &)
    variables = environment.merge(LockedGems.environment([*LockedGems.needed, "ferro-kdl"]))
    words = [*settings["strykerMutator.server.args"], "--", *RunLimits::CONCURRENCY]
    ChildRun.popen3(variables, *PymPaths::COMMAND, *words, chdir: root, err: File::NULL) do |input, output, _, _|
      client = ServedClient.new(input, output)
      yield(EditorExtension.new(client)).tap { client.hang_up }
    end
  end

  # What the editor shows, in the facts that the page states.
  private def session(extension, root)
    extension.configure
    discovered = extension.discover.dig(FILE.to_sym, :mutants).size
    missed, before = verification(extension)
    PageChange.new(block("Write the poka-yoke that rejects it", "diff")).make(root)
    { discovered:, **before, **after_change(extension, missed) }
  end

  # The first red rabbit that the first verification missed, and the facts of the verification.
  private def verification(extension)
    results = extension.run_file(FILE)
    failed = results.reject { |each| extension.passed?(each) }
    missed = failed.first
    facts = {
      passed: results.count { |each| extension.passed?(each) },
      failed: failed.map { |each| extension.label(each) },
      message: extension.message(missed),
      change: "#{missed[:replacement]}\n",
    }
    [missed, facts]
  end

  private def after_change(extension, missed)
    results = extension.run_file(FILE)
    {
      passed_after: results.count { |each| extension.passed?(each) },
      killed_by: same(results, missed)[:killedBy].first,
    }
  end

  private def same(results, missed)
    results.find { |each| each.values_at(:location, :replacement) == missed.values_at(:location, :replacement) }
  end

  # The facts that the page states.
  private def said
    text = File.read(File.join(__dir__, "../../docs", PAGE))
    facts = stated(text).merge(change: block("A red rabbit at the end of the week of grace", "text"))
    facts.slice(:discovered, :passed, :failed, :message, :change, :passed_after, :killed_by)
  end

  # Each fact that +text+ states by the words around it: a count as an
  # Integer, and the red rabbits marked as failed as a list of their labels.
  private def stated(text)
    facts = SAYS.to_h { |name, pattern| [name, text[pattern, 1]] }
    counts = %i[discovered passed passed_after].to_h { |name| [name, Integer(facts[name], 10)] }
    facts.merge(counts, failed: text.match(SAYS[:failed]).captures)
  end

  # The settings that the page writes, which the test starts `pym` with,
  # but for the learner's path of `pym`.
  private def settings
    found = JSON.parse(block("Install the editor extension", "jsonc").lines.drop(1).join)
    raise(ArgumentError, "The page's settings are #{found.keys}.") unless found.keys == SETTINGS

    found
  end

  # The one block of +language+ under +heading+.
  private def block(heading, language)
    found = page.blocks(heading).select { |each, _| each == language }
    raise(ArgumentError, "#{found.size} #{language} blocks under #{heading}.") unless found.one?

    found.first.last
  end

  private def page
    @page ||= DocSnippets.of(PAGE)
  end
end
