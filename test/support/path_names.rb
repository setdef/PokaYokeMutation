# frozen_string_literal: true

require_relative("../test_helper")

# Whether a path's folder holds a name, from one listing of each folder. A look
# at each name that a `require` might mean took 5 of the 32 seconds that the
# check of loaded constants took beside 96 busy processes on Windows, against
# 0.25 of 1.7 seconds on an idle computer.
class PathNames
  def initialize
    @names = Hash.new { |known, folder| known[folder] = names_in(folder) }
  end

  # Whether a file or folder with the path's name is in the path's folder.
  def named?(path)
    @names[File.dirname(path)].include?(File.basename(path))
  end

  private def names_in(folder)
    Dir.children(folder).to_set
  rescue Errno::ENOENT, Errno::ENOTDIR
    Set.new
  end
end
