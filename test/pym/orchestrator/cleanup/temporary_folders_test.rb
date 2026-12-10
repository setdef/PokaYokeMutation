# frozen_string_literal: true

require_relative("../../../support/manual_clock")
require_relative("../../../test_helper")
require "fileutils"
require "minitest/mock"
require "pym/orchestrator/cleanup/temporary_folders"
require "tmpdir"

module PokaYokeMutation
  # Checks the folders that a run makes in the system's temporary folder, and
  # which of them it left.
  #
  # This class runs serially because its tests replace `FileUtils.remove_entry`, which every thread shares.
  class TemporaryFoldersTest < Minitest::Test
    def setup
      super
      @folders = Orchestrator::Cleanup::TemporaryFolders.new
      @made = []
    end

    def teardown
      super
      @made.each { |path| FileUtils.remove_entry(path, true) }
    end

    def test_a_folder_is_made_in_the_system_temporary_folder_with_the_prefix
      path = made("pym-test-")

      assert_equal([Dir.tmpdir, true], [File.dirname(path), File.basename(path).start_with?("pym-test-")])
      assert_path_exists(path)
    end

    def test_a_folder_that_was_made_and_not_removed_is_left
      path = made("pym-test-")

      assert_equal([path], @folders.left)
    end

    def test_a_folder_that_was_removed_is_not_left
      path = made("pym-test-")
      @folders.remove(path)

      assert_equal([[], false], [@folders.left, File.exist?(path)])
    end

    def test_a_folder_that_cannot_be_removed_stays_and_is_left
      path = made("pym-test-")

      FileUtils.stub(:remove_entry, -> (*) { raise(Errno::EACCES, path) }) do
        assert_raises(Errno::EACCES) { @folders.remove(path) }
      end

      assert_equal([path], @folders.left)
    end

    def test_a_forced_removal_that_cannot_delete_a_folder_leaves_it_without_raising
      path = made("pym-test-")
      FileUtils.stub(:remove_entry, -> (*) {}) { @folders.remove_quietly(path) }

      assert_equal([path], @folders.left)
    end

    def test_a_folder_that_was_forgotten_is_not_left_though_it_stays
      path = made("pym-test-")
      @folders.forget(path)

      assert_equal([[], true], [@folders.left, File.exist?(path)])
    end

    def test_a_folder_that_something_else_deleted_is_not_left
      path = made("pym-test-")
      FileUtils.remove_entry(path)

      assert_empty(@folders.left)
    end

    def test_the_folders_of_one_set_are_not_the_folders_of_another
      made("pym-test-")

      assert_empty(Orchestrator::Cleanup::TemporaryFolders.new.left)
    end

    def test_a_folder_is_deleted_while_the_limit_of_the_cleanup_has_not_passed
      clock = ManualClock.new
      limit = Orchestrator::Cleanup::Limit::Countdown.new(10, clock:)
      folders = Orchestrator::Cleanup::TemporaryFolders.new(limit)
      path = folders.make("pym-test-")
      limit.start
      clock.advance(9)
      folders.remove(path)

      assert_equal([[], false], [folders.left, File.exist?(path)])
    end

    def test_a_folder_is_left_once_the_limit_of_the_cleanup_has_passed
      clock = ManualClock.new
      limit = Orchestrator::Cleanup::Limit::Countdown.new(10, clock:)
      folders = Orchestrator::Cleanup::TemporaryFolders.new(limit)
      path = folders.make("pym-test-")
      @made << path
      limit.start
      clock.advance(10)
      folders.remove(path)

      assert_equal([[path], true], [folders.left, File.exist?(path)])
    end

    def test_a_folder_whose_deletion_runs_past_the_limit_is_left
      limit = Orchestrator::Cleanup::Limit::Countdown.new(0.05)
      folders = Orchestrator::Cleanup::TemporaryFolders.new(limit)
      path = folders.make("pym-test-")
      @made << path
      limit.start
      FileUtils.stub(:remove_entry, -> (*) { sleep(30) }) { folders.remove_quietly(path) }

      assert_equal([path], folders.left)
    end

    private def made(prefix)
      @folders.make(prefix).tap { |path| @made << path }
    end
  end
end
