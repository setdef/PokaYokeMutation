# frozen_string_literal: true

require_relative("support/folder_removal")
require_relative("test_helper")

# Whether the deletion of a folder waits for the processes that still hold
# its files, and fails when they hold them for longer than a run's end takes,
# leaving out the seconds in which the disk kept the tests waiting.
class FolderRemovalTest < Minitest::Test
  parallelize_me!

  # Stands in for FileUtils: refuses +refusals+ deletions, then deletes.
  class Refusing
    attr_reader :asked

    def initialize(refusals)
      @refusals = refusals
      @asked = 0
    end

    def remove_entry(folder)
      @asked += 1
      raise(Errno::EACCES, folder) if @asked <= @refusals

      FileUtils.remove_entry(folder)
    end
  end

  def test_a_folder_that_a_process_holds_for_a_moment_is_deleted_once_it_lets_go
    folder = Dir.mktmpdir("pym-removal-")
    refusing = Refusing.new(2)
    FolderRemoval.remove(folder, files: refusing, seconds: 30)

    assert_equal([3, false], [refusing.asked, Dir.exist?(folder)])
  end

  def test_a_folder_that_a_process_holds_for_longer_than_the_seconds_raises_the_refusal
    folder = Dir.mktmpdir("pym-removal-")
    refusing = Refusing.new(Float::INFINITY)

    assert_raises(Errno::EACCES) { FolderRemoval.remove(folder, files: refusing, seconds: 0.2) }
    assert_operator(refusing.asked, :>, 1)
  ensure
    FileUtils.remove_entry(folder) if folder
  end

  def test_the_seconds_in_which_the_disk_kept_the_tests_waiting_dont_count
    folder = Dir.mktmpdir("pym-removal-")
    refusing = Refusing.new(5)
    FolderRemoval.remove(folder, files: refusing, seconds: 0.1, waits: Struct.new(:counted).new(0.0))

    assert_equal([6, false], [refusing.asked, Dir.exist?(folder)])
  end

  def test_a_temporary_folder_is_deleted_after_the_block_and_the_block_gives_its_value
    kept = nil
    value = FolderRemoval.temporary("pym-removal-") do |folder|
      kept = folder
      File.write(File.join(folder, "held"), "")
      :given
    end

    assert_equal([:given, false], [value, Dir.exist?(kept)])
  end
end
