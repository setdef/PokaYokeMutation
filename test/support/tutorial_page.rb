# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../test_helper")
require_relative("child_run")
require_relative("ci_environments")
require_relative("example_bundle")
require_relative("folder_removal")
require_relative("locked_gems")
require "fileutils"
require "rbconfig"
require "shellwords"

# A page of docs/tutorials, read as the steps that a learner takes, so that a
# test takes them too, in a copy of the tutorial's folder of docs/examples,
# and a change to the page is a change to what the test runs. The page's
# fenced blocks are its steps, in order:
#
# - a block whose first line is a comment that names a path (`# bin/ci`,
#   `// .config/pym/config.kdl`) is a file that the learner writes there, whole;
# - a `diff` block is a change to the file that its `+++` line names: the
#   lines it marks with `-`, with the unmarked lines around them, become the
#   lines it marks with `+`, with the same lines around them;
# - each line of an `sh` block is a command that the learner runs in the copy;
# - a `text` block is part of what the last command printed, its standard
#   output and standard error together, as a terminal shows them.
#
# A date and time, and how long something took, differ from run to run, so
# both sides are compared without them.
class TutorialPage
  ROOT = File.expand_path("../..", __dir__)
  BLOCK = /^```(?<language>[a-z]*)\n(?<body>.*?)^```$/m
  private_constant(:ROOT, :BLOCK)

  # One output that the page shows, and what its command printed, each without
  # what differs from run to run.
  Output = Data.define(:shown, :printed)
  public_constant(:Output)

  # The learner, who takes each step in the copy, with the environment that
  # the commands run in and the folder of their heartbeat (see
  # ChildRun.capture3_in), one for the whole page, so that a run of `pym
  # verify --incremental` finds the heartbeat where the run before it did.
  class Learner
    FILE = %r{\A(?:#|//) (?<path>[\w./-]+)\n}
    VARYING = {
      /\d{4}-\d\d-\d\d \d\d:\d\d:\d\d UTC/ => "(a date and time) UTC",
      /\b\d+ (?:ms|seconds?)\b/ => "(a time)",
    }.freeze
    # The programs that the commands name, as the test starts them: `pym` from
    # this working copy, and Ruby as the suite runs.
    PROGRAMS = { pym: PymPaths::COMMAND, ruby: [RbConfig.ruby] }.freeze
    private_constant(:FILE, :VARYING, :PROGRAMS)

    def initialize(root, environment, beats)
      @root = root
      @environment = environment
      @beats = beats
      @printed = ""
    end

    # Takes the step that the block of +language+ holds, and gives the
    # output that it shows, or nil for a step that shows none.
    def take(language, body)
      case language
      when "text" then return Output.new(comparable(body), comparable(@printed))
      when "sh" then @printed = run(body)
      when "diff" then change(body)
      else write(body)
      end
      nil
    end

    # What the last command of +body+ printed.
    private def run(body)
      commands = body.lines(chomp: true)
      commands.reject!(&:empty?)
      outputs = commands.map { |line| printed(line) }
      outputs.last
    end

    private def printed(line)
      program, *words = Shellwords.split(line)
      command = [*PROGRAMS.fetch(program.to_sym) { [program] }, *words]
      ChildRun.capture2e_in(@root, @environment, command, beats: @beats).first
    end

    private def write(body)
      path = body[FILE, :path] or return

      file = File.join(@root, path)
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, body)
    end

    # Raises when the file doesn't hold the lines that the change replaces, so
    # a page whose change no longer fits its example fails the test that
    # reads it.
    private def change(body)
      _, path, *lines = body.lines
      file = File.join(@root, path.delete_prefix("+++ ").chomp)
      before = side(lines, "+")
      text = File.read(file)
      raise(ArgumentError, "#{file} doesn't hold the lines that the change replaces.") unless text.include?(before)

      File.write(file, text.sub(before, side(lines, "-")))
    end

    # The lines of a change without those marked +other+, and without their
    # marks.
    private def side(lines, other)
      kept = lines.reject { |line| line.start_with?(other) }
      kept.join.gsub(/^[ +-]/, "")
    end

    private def comparable(text)
      VARYING.reduce(text) { |changed, (pattern, word)| changed.gsub(pattern, word) }
    end
  end
  private_constant(:Learner)

  # None of the computer's own git configuration, and an identity for the
  # commits that the learner makes.
  GIT = {
    GIT_CONFIG_GLOBAL: File::NULL,
    GIT_CONFIG_SYSTEM: File::NULL,
    GIT_AUTHOR_NAME: "Learner",
    GIT_AUTHOR_EMAIL: "learner@example.com",
    GIT_COMMITTER_NAME: "Learner",
    GIT_COMMITTER_EMAIL: "learner@example.com",
  }.freeze
  private_constant(:GIT)

  def self.of(page)
    new(File.read(File.join(ROOT, "docs", page)))
  end

  def initialize(markdown)
    @steps = markdown.scan(BLOCK)
  end

  # Each output that the page shows, after the steps before it ran in a copy
  # of the folder +example+ of docs/examples.
  def outputs(example)
    FolderRemoval.temporary("pym-tutorial-") do |root|
      FileUtils.cp_r(File.join(ROOT, "docs", "examples", example, "."), root)
      FolderRemoval.temporary("pym-tutorial-programs-") { |programs| taken(root, programs) }
    end
  end

  # The outputs of the steps that a learner takes in +root+, with the example's
  # bundle, which the learner installs in +programs+.
  private def taken(root, programs)
    bundle = ExampleBundle.new(programs)
    bundle.install(root)
    ChildRun.with_beats do |beats|
      learner = Learner.new(root, environment(programs).merge(bundle.environment), beats)
      @steps.filter_map { |language, body| learner.take(language, body) }
    end
  end

  # The gems that `pym` reads a KDL file with, and a `pym` on the PATH, for a
  # script of the learner's that runs it, as the one that the learner
  # installed would be: a shell script, and a batch file for Windows.
  private def environment(programs)
    script = File.join(programs, "pym")
    File.write(script, "#!/bin/sh\nexec #{Shellwords.join(PymPaths::COMMAND)} \"$@\"\n")
    File.chmod(0o755, script)
    quoted = PymPaths::COMMAND.map { |word| %("#{word}") }
    File.write("#{script}.cmd", "@#{quoted.join(' ')} %*\r\n")
    path = [programs, ENV.fetch("PATH", "")].join(File::PATH_SEPARATOR)
    own = { **CIEnvironments::CLEARED, **GIT, PATH: path }.transform_keys(&:to_s)
    LockedGems.environment([*LockedGems.needed, "ferro-kdl"]).merge(own)
  end
end
