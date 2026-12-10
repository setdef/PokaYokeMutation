# frozen_string_literal: true

require_relative("../test_helper")

# The real path of each path, each found once: a file's folder's real path and
# the file's name, unless the file is a symbolic link. A call of File.realpath
# costs time on Windows in proportion to the load on the computer, and a call
# for each of the suite's files took 15 of the 32 seconds that the check of
# loaded constants took beside 96 busy processes, where a call for each folder
# takes little.
class RealPaths
  def initialize
    @files = Hash.new { |known, path| known[path] = real_file(path) }
    @folders = Hash.new { |known, folder| known[folder] = File.realpath(folder) }
  end

  # Raises Errno::ENOENT for a path whose folder doesn't exist.
  def real(path)
    @files[path]
  end

  private def real_file(path)
    return File.realpath(path) if File.symlink?(path)

    File.join(@folders[File.dirname(path)], File.basename(path))
  end
end
