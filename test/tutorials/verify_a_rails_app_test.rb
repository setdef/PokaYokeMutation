# frozen_string_literal: true

require_relative("../support/child_run")
require_relative("../support/doc_snippets")
require_relative("../support/example_bundle")
require_relative("../support/folder_removal")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "fileutils"
require "shellwords"

# Follows the tutorial "Verify the poka-yokes of a Rails app" as a learner
# does, in a copy of the folder it starts from, docs/examples/shop/rails, so
# that the page shows only what its commands print. Each section of the page
# is read in its order: a Ruby block in the first section is a file of the
# copy as it is, and one in a later section is a file that the learner
# writes, whole; a diff block is a change to the file that its "+++" line
# names; each line of a shell block is a command; and a text block is output
# that the last command printed, word for word.
#
# Before the learner gives each process a database of its own, the processes
# that `pym` runs at once may collide over the app's one database file, and
# which red rabbits a collision rejects differs from run to run, so the page
# shows no output of that step, and the test checks only that the learner's
# script ran three verifications. After the hook, the test checks that a
# process had a database file named for its PYM_WORKER, and the page's
# output, which is the same in every run.
#
# The app's gems are those that the suite's bundle installed for the Ruby
# that the tests' projects run on (see ProjectsRuby), so `bundle install`
# installs nothing and reaches no network. An install of the example's bundle
# from the suite's gem files, as ExampleBundle#install does it, would compile
# Nokogiri, SQLite, and other extensions in every run. The rest of the
# example's Bundler settings are ExampleBundle's.
class VerifyARailsAppTest < Minitest::Test
  include WholeRuns

  PAGE = "tutorials/verify-a-rails-app.md"
  EXAMPLE = File.expand_path("../../docs/examples/shop/rails", __dir__)
  # The headings of the sections of the page, in order.
  SECTIONS = [
    "Start from the Rails app",
    "Verify the poka-yokes",
    "Verify again, three times",
    "Give each process a database of its own",
    "Verify with one process at a time",
    "Answer the miss in the model",
  ].freeze
  # The section whose Ruby blocks show files of the copy as they are.
  SHOWN = "Start from the Rails app"
  # The lines that hold the license of the example's files, which the page
  # leaves out of what it shows.
  LICENSE = /^# SPDX-.*\n\n?/
  # A block's first line, which names its file.
  FILE = /\A# (?<path>\S+)\n/
  # What the learner's script prints for three verifications, whose numbers
  # differ from run to run before each process has a database of its own.
  VERIFIED = /Verification [1-3]: Miss rate \d+\.\d\d%, in the \w+ zone\. Rejected on a locked database: \d+\.\n/
  THREE_VERIFICATIONS = /\A#{VERIFIED}{3}The three verifications took [\d.]+ seconds\.\n\z/
  # The miss rate that the last verification of the page ends with.
  ANSWERED = "Miss rate 0.00%, in the green zone.\n"
  private_constant(:ANSWERED, :EXAMPLE, :FILE, :LICENSE, :PAGE, :SECTIONS, :SHOWN, :THREE_VERIFICATIONS, :VERIFIED)

  # What the learner has: the copy, the environment of its commands, and what
  # the last command printed.
  class Learner < Data.define(:root, :environment, :printed)
    # The command that the learner's +line+ runs, or nil for one that copies
    # the example, which the test's copy stands for. `pym` runs this working
    # copy, Ruby is the projects', and each verification runs as many
    # processes at once as RunLimits allows, unless the line says how many.
    def command(line)
      program, *words = Shellwords.split(line)
      case program
      when "pym" then [*PymPaths::COMMAND, *words, *limited(words)]
      when "ruby" then [ProjectsRuby.gems.ruby, *words, *limited(words)]
      when "bin/rails" then [ProjectsRuby.gems.ruby, program, *words]
      when "bundle" then ProjectsRuby.gems.bundle_command(*words, "--local")
      end
    end

    # The file that the block +code+ names in its first line.
    def file(code)
      File.join(root, code[FILE, :path])
    end

    private def limited(words)
      (words.include?("init") || words.include?("--concurrency")) ? [] : RunLimits::CONCURRENCY
    end
  end
  private_constant(:Learner)

  def test_each_section_shows_what_its_commands_print
    FolderRemoval.temporary("pym-tutorial-") do |root|
      FileUtils.cp_r(File.join(EXAMPLE, "."), root)
      last = FolderRemoval.temporary("pym-tutorial-programs-") do |programs|
        SECTIONS.reduce(Learner.new(root, environment(programs), "")) do |learner, heading|
          follow(heading, learner)
        end
      end

      assert_includes(last.printed, ANSWERED)
    end
  end

  private def page
    @page ||= DocSnippets.of(PAGE)
  end

  # The learner after the steps of the section under +heading+, whose checks
  # have passed.
  private def follow(heading, learner)
    after = page.blocks(heading).reduce(learner) { |acc, (language, code)| take(heading, acc, language, code) }
    check(heading, after)
    after
  end

  private def take(heading, learner, language, code)
    case language
    when "sh" then code.lines(chomp: true).reduce(learner) { |acc, elem| ran(acc, elem) }
    when "ruby" then file(heading, learner, code)
    when "diff" then change(learner, code)
    else printed(heading, learner, code)
    end
  end

  private def printed(heading, learner, text)
    assert_includes(learner.printed, text, "#{heading} shows output that its command didn't print.")
    learner
  end

  # The learner after the command on +line+.
  private def ran(learner, line)
    command = learner.command(line) or return learner
    out, err, status = ChildRun.capture3_in(learner.root, learner.environment, command)

    assert_equal(0, status.exitstatus, "#{line}\n#{out}#{err}")
    learner.with(printed: out + err)
  end

  # In the first section, the file that the block names holds the rest of the
  # block, below the license. In a later one, the learner writes the block to
  # the file that it names.
  private def file(heading, learner, code)
    path = learner.file(code)
    if heading == SHOWN
      assert_includes(File.read(path).gsub(LICENSE, ""), code.lines.drop(1).join)
    else
      File.write(path, code)
    end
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

  # The checks of what the page says in words about its steps: the copy is of
  # the example, the learner's script ran three verifications, and the hook
  # gave a process a database file named for its PYM_WORKER, from 0.
  private def check(heading, learner)
    case heading
    when SHOWN then assert_includes(page.blocks(heading).first.last, "docs/examples/shop/rails")
    when "Verify again, three times" then assert_match(THREE_VERIFICATIONS, learner.printed)
    when "Give each process a database of its own" then assert_path_exists(learner.file("# storage/test-0.sqlite3\n"))
    end
  end

  # The environment of the learner's commands: `pym`'s gems, as the suite
  # gives them to the processes it starts; ExampleBundle's Bundler settings,
  # with the gems where the suite's bundle installed them for the projects'
  # Ruby; and on the PATH, a `pym` for the learner's script, in +programs+,
  # then the projects' Ruby, which a `ruby` that Rails starts finds, as the
  # learner's would.
  private def environment(programs)
    bundle = ExampleBundle.new(programs).environment.merge({ BUNDLE_PATH: gems_folder }.transform_keys(&:to_s))
    folders = [installed(programs), File.dirname(ProjectsRuby.gems.ruby), ENV.fetch("PATH", "")]
    gems = LockedGems.environment([*LockedGems.needed, "ferro-kdl"])
    command_environment(Dir.tmpdir, { PATH: folders.join(File::PATH_SEPARATOR) }).merge(gems, bundle)
  end

  # The folder of a `pym` that runs this working copy, as the one that the
  # learner installed would: a shell script, and a batch file for Windows.
  private def installed(programs)
    script = File.join(programs, "pym")
    File.write(script, "#!/bin/sh\nexec #{Shellwords.join(PymPaths::COMMAND)} \"$@\"\n")
    File.chmod(0o755, script)
    words = PymPaths::COMMAND.map { |word| %("#{word}") }
    File.write("#{script}.cmd", "@#{words.join(' ')} %*\r\n")
    programs
  end
end
