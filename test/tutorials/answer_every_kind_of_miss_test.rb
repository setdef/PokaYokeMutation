# frozen_string_literal: true

require_relative("../support/child_run")
require_relative("../support/doc_snippets")
require_relative("../support/example_bundle")
require_relative("../support/folder_removal")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "fileutils"
require "json"

# Follows the tutorial "Answer every kind of miss" as a learner does, in a copy
# of the folder it starts from, docs/examples/shop/coupons, so that the page
# shows only what `pym` prints. Each section of the page is read in its order:
# a Ruby block is a file of the copy as it is, a diff block is a change to the
# copy, a line of a shell block that starts with `pym` is a run of `pym`, and a
# text block is output that the last run printed, word for word. A change to
# the page, to the folder, or to what `pym` prints that makes them disagree
# fails the test.
class AnswerEveryKindOfMissTest < Minitest::Test
  include WholeRuns

  PAGE = "tutorials/answer-every-kind-of-miss.md"
  EXAMPLE = File.expand_path("../../docs/examples/shop/coupons", __dir__)
  # The headings of the sections of the page, in order.
  SECTIONS = [
    "Start from the coupons",
    "Verify the poka-yokes of the coupons",
    "A line that no poka-yoke checks",
    "Code that nothing calls",
    "A red rabbit that the team accepts",
    "A name that isn't a language construct's",
    "Verify only the file you work on",
    "The miss rate with every miss answered",
  ].freeze
  # The lines that hold the license of the example's files, which the page
  # leaves out of what it shows.
  LICENSE = /^# SPDX-.*\n\n?/
  # The words of a `pym` command in a shell block.
  COMMAND = /^pym (?<words>.+)$/
  # A line of a diff block that marks the change as wrong, which is the
  # page's and not the file's.
  WRONG = /\A# Wrong:/
  # What the permit comment gives as its reason.
  REASON = /# pym permit next-line \w+: (?<reason>.+)$/
  # The log's data in the HTML log.
  REPORT = /\.report = (?<json>.+);$/
  private_constant(:PAGE, :EXAMPLE, :SECTIONS, :LICENSE, :COMMAND, :WRONG, :REASON, :REPORT)

  Run = Data.define(:status, :output)
  private_constant(:Run)

  def test_each_section_shows_what_pym_prints_for_its_steps
    FolderRemoval.temporary("pym-tutorial-") do |root|
      FileUtils.cp_r(File.join(EXAMPLE, "."), root)
      last = FolderRemoval.temporary("pym-tutorial-bundle-") { |folder| follow_sections(root, folder) }

      assert_equal([0, [[14, "StringLiteral", permit_reason]]], [last.status, ignored(root)])
    end
  end

  # The last run of `pym` in the sections' steps. Each run gets the example's
  # bundle, which ExampleBundle installs into +folder+ first.
  private def follow_sections(root, folder)
    bundle = ExampleBundle.new(folder)
    bundle.install(root)
    SECTIONS.reduce(Run.new(nil, "")) do |run, heading|
      follow(root, bundle, heading, run)
    end
  end

  private def page
    @page ||= DocSnippets.of(PAGE)
  end

  private def follow(root, bundle, heading, last)
    page.blocks(heading).reduce(last) do |run, (language, code)|
      case language
      when "ruby" then shown(root, code).then { run }
      when "diff" then change(root, code).then { run }
      when "sh" then run_commands(root, bundle, code, run)
      else printed(run, code, heading)
      end
    end
  end

  private def printed(run, text, heading)
    assert_includes(run.output, text, "#{heading} shows output that pym didn't print.")
    run
  end

  private def run_commands(root, bundle, code, run)
    code.scan(COMMAND).reduce(run) do |_, (words)|
      flags = [*words.split, *RunLimits::CONCURRENCY]
      environment = command_environment(Dir.tmpdir, bundle.environment)
      out, err, status = ChildRun.capture3_in(root, environment, [*PymPaths::COMMAND, *flags])

      assert_equal(0, status.exitstatus, err)
      Run.new(status.exitstatus, out + err)
    end
  end

  # The file that the block names in its first line holds the rest of the
  # block, below the license.
  private def shown(root, code)
    path = code[/\A# (\S+)\n/, 1]

    assert_includes(File.read(File.join(root, path)).gsub(LICENSE, ""), code.lines.drop(1).join)
  end

  # The lines of the diff that start with a space or a "-" are in one file of
  # lib/ or test/, and the lines that start with a space or a "+" take their
  # place.
  private def change(root, diff)
    lines = diff.lines.grep_v(WRONG)
    before = kept(lines, "-")
    file = holding(root, before)
    File.write(file, File.read(file).sub(before) { kept(lines, "+") })
  end

  # The one file of lib/ or test/ that holds +text+.
  private def holding(root, text)
    paths = Dir.glob(%w[lib/*.rb test/*.rb], base: root).map { |path| File.join(root, path) }
    found = paths.select { |path| File.read(path).include?(text) }

    assert_equal(1, found.size, "One file holds the lines that the diff changes:\n#{text}")
    found.first
  end

  # The lines of a diff with no mark or with +mark+, without their marks. An
  # empty line is an empty line of the file, which an editor may have written
  # without its mark.
  private def kept(lines, mark)
    marks = [" ", mark]
    found = lines.filter_map do |line|
      next line if line == "\n"

      mark_of_line = line.chr
      line.delete_prefix(mark_of_line) if marks.include?(mark_of_line)
    end
    found.join
  end

  # The reason of the right permit comment that the page shows.
  private def permit_reason
    page.blocks("A red rabbit that the team accepts").map(&:last).join[REASON, :reason]
  end

  # The line, the language construct, and the reason of each red rabbit that
  # the HTML log gives the status Ignored.
  private def ignored(root)
    html = File.read(File.join(root, "reports", "mutation", "mutation.html"))
    report = JSON.parse(html[REPORT, :json])
    mutants = report["files"].values.flat_map { |file| file["mutants"] }
    mutants.filter_map do |mutant|
      next unless mutant["status"] == "Ignored"

      [mutant.dig("location", "start", "line"), mutant["mutatorName"], mutant["statusReason"]]
    end
  end
end
