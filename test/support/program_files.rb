# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "tmpdir"

# Paths for the tests of the variable that holds the path of the project's
# Ruby: a program that can start, and a path of each kind that can't.
#
# `executable` ends in `.exe` and has its execute bit, so that Windows, which
# reads the name, and every other system, which reads the bit, both start it.
# `launcher` holds the start of a Windows program, and has no `.exe` and no
# execute bit: Windows starts it, and every other system can't. `plain` has
# none of these. None is a real Ruby: no test starts them.
module ProgramFiles
  Paths = Data.define(:executable, :launcher, :plain, :folder, :missing)
  private_constant(:Paths)

  # Runs the block with the paths of a program, a launcher, a file that isn't a
  # program, a folder, and a path that holds nothing, all inside one folder
  # that goes when the block ends.
  def with_paths
    Dir.mktmpdir("pym-program-files") do |root|
      paths = Paths.new(*%w[ruby.exe launcher ruby.txt folder missing].map { |name| File.join(root, name) })
      write_file(paths.executable, "", 0o755)
      write_file(paths.launcher, "MZ", 0o644)
      write_file(paths.plain, "", 0o644)
      FileUtils.mkdir_p(paths.folder)
      yield(paths)
    end
  end

  private def write_file(path, content, mode)
    File.binwrite(path, content)
    File.chmod(mode, path)
  end
end
