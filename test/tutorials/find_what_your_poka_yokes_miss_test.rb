# frozen_string_literal: true

require_relative("../support/child_run")
require_relative("../support/doc_snippets")
require_relative("../support/example_bundle")
require_relative("../support/folder_removal")
require_relative("../support/stand_in_terminal")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/cli"
require "shellwords"
require "stringio"

module PokaYokeMutation
  # Runs `pym init` in the folder +root+, as `pym` takes it, with +terminal+
  # for its input and the two streams for its output, and gives its status.
  module ::InitAtATerminal
    def self.call(root, terminal, out, err)
      Orchestrator::CLI.call(%w[init], stdin: terminal, stdout: out, stderr: err, env: {}, root:)
    end
  end
end

# Follows the tutorial "Find the defects your poka-yokes miss" as a learner
# does, in a copy of the folder it starts from, docs/examples/shop/first, so
# that the page shows only what its commands print. Each section of the page
# is read in its order: a Ruby block in the first section is a file of the copy
# as it is; a KDL block is the configuration file as `pym init` wrote it; a
# diff block is a change to the file that its "+++" line names; each line of a
# shell block is a command; and a text block is output that the last command
# printed, its standard output and standard error together, as a terminal
# shows them.
#
# The learner clones the repository, copies the folder, and installs `pym`
# with RubyGems; the test's copy stands for the first two, and this working
# copy's `pym` for the third. `pym init` asks its questions only at a
# terminal, so the test runs it with a stand-in for one, at which the learner
# presses Enter at each question, as the page says.
class FindWhatYourPokaYokesMissTest < Minitest::Test
  include WholeRuns

  PAGE = "tutorials/find-what-your-poka-yokes-miss.md"
  EXAMPLE = File.expand_path("../../docs/examples/shop/first", __dir__)
  # The headings of the sections of the page, in order.
  SECTIONS = [
    "Start from Acme's shop",
    "Install pym",
    "Write the configuration file",
    "Verify the poka-yokes",
    "Strengthen a poka-yoke",
    "Implement a poka-yoke",
    "Pull the andon cord",
  ].freeze
  # The section whose Ruby blocks show files of the copy as they are.
  SHOWN = "Start from Acme's shop"
  # The lines that hold the license of the example's files, which the page
  # leaves out of what it shows.
  LICENSE = /^# SPDX-.*\n\n?/
  # A block's first line, which names its file.
  FILE = /\A# (?<path>\S+)\n/
  # What differs from run to run, or from release to release, with the words
  # that both sides are compared with in its place.
  VARYING = {
    /\b\d+ (?:ms|seconds?)\b/ => "(a time)",
    /\A\d+\.\d+\.\d+\n\z/ => "(a version)\n",
    / +$/ => "",
  }.freeze
  private_constant(:PAGE, :EXAMPLE, :SECTIONS, :SHOWN, :LICENSE, :FILE, :VARYING)

  # What the learner has: the copy, the environment of its commands, the
  # example's bundle, what the last command printed, and its exit status.
  class Learner < Data.define(:root, :environment, :bundle, :printed, :status)
    # The words that start a command that the test's copy, or this working
    # copy's `pym`, stands for.
    STOOD_FOR = [%w[git clone], %w[cp], %w[cd], %w[gem install]].freeze
    private_constant(:STOOD_FOR)

    # The learner after the command on +line+.
    def after(line)
      words = Shellwords.split(line)
      return self if STOOD_FOR.any? { |start| words.first(start.size) == start }

      case words
      when ["echo", "$?"] then with(printed: "#{status}\n")
      when %w[bundle install] then tap { bundle.install(root) }
      when %w[pym init] then initialized
      else ran(words)
      end
    end

    # The file that the block +code+ names in its first line.
    def file(code)
      File.join(root, code[FILE, :path])
    end

    private def ran(words)
      out, err, ended = ChildRun.capture3_in(root, environment, command(words))
      with(printed: out + err, status: ended.exitstatus)
    end

    # `pym` runs this working copy, with as many processes at once as
    # RunLimits allows. Any other command is Bundler's, the projects' Ruby's.
    private def command(words)
      program, *rest = words
      case program
      when "pym" then [*PymPaths::COMMAND, *rest, *RunLimits::CONCURRENCY]
      else ProjectsRuby.gems.bundle_command(*rest)
      end
    end

    # `pym init`, at a terminal where the learner presses Enter at each of
    # its two questions. The terminal shows each question, then the Enter
    # that answers it.
    private def initialized
      out = StringIO.new
      err = StringIO.new
      terminal = StandInTerminal.new("", "") { err.write("\n") }
      ended = InitAtATerminal.call(root, terminal, out, err)
      with(printed: err.string + out.string, status: ended)
    end
  end
  private_constant(:Learner)

  def test_each_section_shows_what_its_commands_print
    FolderRemoval.temporary("pym-tutorial-") do |root|
      FileUtils.cp_r(File.join(EXAMPLE, "."), root)
      last = FolderRemoval.temporary("pym-tutorial-programs-") do |programs|
        bundle = ExampleBundle.new(programs)
        learner = Learner.new(root, environment(bundle), bundle, "", 0)
        SECTIONS.reduce(learner) { |acc, elem| follow(elem, acc) }
      end

      assert_equal(0, last.status)
    end
  end

  private def page
    @page ||= DocSnippets.of(PAGE)
  end

  private def follow(heading, learner)
    page.blocks(heading).reduce(learner) { |acc, (language, code)| take(heading, acc, language, code) }
  end

  private def take(heading, learner, language, code)
    case language
    when "sh" then code.lines(chomp: true).reduce(learner) { |acc, elem| acc.after(elem) }
    when "ruby" then shown(heading, learner, code)
    when "kdl" then written(heading, learner, code)
    when "diff" then change(learner, code)
    else printed(heading, learner, code)
    end
  end

  private def printed(heading, learner, text)
    assert_includes(comparable(learner.printed), comparable(text), "#{heading} shows output that wasn't printed.")
    learner
  end

  private def comparable(text)
    VARYING.reduce(text) { |changed, (pattern, words)| changed.gsub(pattern, words) }
  end

  # In the first section, the file that the block names holds the rest of the
  # block, below the license.
  private def shown(heading, learner, code)
    assert_equal(SHOWN, heading)
    assert_includes(File.read(learner.file(code)).gsub(LICENSE, ""), code.lines.drop(1).join)
    learner
  end

  # The configuration file holds what the block shows, whole.
  private def written(heading, learner, code)
    assert_equal(code, File.read(File.join(learner.root, ".config", "pym", "config.kdl")), heading)
    learner
  end

  # The lines of the diff that start with a space or a "-" are in the file
  # that its "+++" line names, and the lines that start with a space or a "+"
  # take their place.
  private def change(learner, diff)
    _, named, *lines = diff.lines
    path = File.join(learner.root, named.delete_prefix("+++ ").chomp)
    before = kept(lines, "-")
    text = File.read(path)

    assert_includes(text, before)
    File.write(path, text.sub(before) { kept(lines, "+") })
    learner
  end

  # The lines of a diff with no mark or with +mark+, without their marks. An
  # empty line is an empty line of the file, which an editor may have written
  # without its mark.
  private def kept(lines, mark)
    found = lines.select { |line| line == "\n" || [" ", mark].include?(line.chr) }
    found.join.gsub(/^[ +-]/, "")
  end

  # The environment of the learner's commands: `pym`'s gems, as the suite
  # gives them to the processes it starts, and ExampleBundle's Bundler
  # settings.
  private def environment(bundle)
    gems = LockedGems.environment([*LockedGems.needed, "ferro-kdl"])
    command_environment(Dir.tmpdir, {}).merge(gems, bundle.environment)
  end
end
