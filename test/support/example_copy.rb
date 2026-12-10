# frozen_string_literal: true

require_relative("child_run")
require_relative("example_bundle")
require_relative("folder_removal")
require_relative("projects_ruby")
require "fileutils"

# A copy of a folder of docs/examples, with the example's bundle installed in
# a folder of its own, where a test takes the steps that a tutorial shows.
class ExampleCopy
  EXAMPLES = File.expand_path("../../docs/examples", __dir__)
  # A line of a Ruby block that stands for lines of the file that the block
  # leaves out.
  GAP = /^\s*# \.\.\..*\n/
  private_constant(:EXAMPLES, :GAP)

  # The copy's folder, the folder of its bundle, and the variables that the
  # bundle's processes get (see ExampleBundle#environment).
  attr_reader :root, :folder, :bundle_environment

  # Yields a copy of +example+, a folder of docs/examples, and deletes it when
  # the block ends.
  def self.open(example)
    FolderRemoval.temporary("pym-tutorial-") do |root|
      FileUtils.cp_r(File.join(EXAMPLES, example, "."), root)
      FolderRemoval.temporary("pym-tutorial-bundle-") { |folder| yield(new(root, folder)) }
    end
  end

  def initialize(root, folder)
    @root = root
    @folder = folder
    bundle = ExampleBundle.new(folder)
    bundle.install(root)
    @bundle_environment = bundle.environment
  end

  # The parts of a Ruby block between its gaps, each with the text of the file
  # that the block's first line names, as a comment.
  def parts(code)
    text = File.read(File.join(@root, code[/\A# (\S+)\n/, 1]))
    code.lines.drop(1).join.split(GAP).map { |part| [text, part] }
  end

  # What the last of the `bundle` commands of a shell block printed, its
  # standard output and standard error together, each run on the projects'
  # Ruby with +environment+.
  def bundle_output(code, environment)
    outputs = code.lines(chomp: true).map do |line|
      _, *words = line.split
      ChildRun.capture2e_in(@root, environment, ProjectsRuby.gems.bundle_command(*words)).first
    end
    outputs.last
  end
end
