# frozen_string_literal: true

require_relative "../test_helper"

# Where a test puts what it writes only to read back within the test: a folder
# that the system keeps in memory, where it has one. A file on a disk waits for
# the disk when other processes are writing to it: the call that makes, writes,
# or removes the file can last a minute, and a test that makes a repository
# with git makes hundreds of them. A folder in memory never waits. Nothing that has to run goes there: the system may
# forbid running a program from it.
module MemoryFolder
  FOLDERS = ["/dev/shm"].freeze
  private_constant(:FOLDERS)

  def self.path
    FOLDERS.find { |folder| File.directory?(folder) && File.writable?(folder) }
  end
end
