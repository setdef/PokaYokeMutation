# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "fileutils"
require "minitest/mock"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/log"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # What a fresh run's folder leaves behind when a process that a test started
  # still holds a file in it, as the process's standard error is. Windows can't
  # delete a file that a process holds open, and Linux and macOS can, so the
  # test checks what holds on every system: the folder is gone, or the log
  # says that it is still there.
  #
  # This class runs serially because its tests replace `FileUtils.remove_entry`, which every thread shares.
  class FreshFolderHeldTest < Minitest::Test
    include IsolationStandIns

    def setup
      super
      @outside = Dir.mktmpdir("pym-held-test-")
    end

    def teardown
      super
      FileUtils.remove_entry(@outside, true)
    end

    def test_a_folder_that_a_process_still_holds_open_is_gone_or_named_in_a_warning
      lines = StringIO.new
      folder = Orchestrator::Isolation::FreshFolder.made(log: Orchestrator::Log.new(lines, "warn"))
      path = folder.path
      holder = hold(folder)

      folder.remove

      said = lines.string

      assert(!Dir.exist?(path) || said.include?(path), "#{path} stands, and the log says: #{said.inspect}")
    ensure
      end_process(holder) if holder
      FileUtils.remove_entry(path, true) if path
    end

    def test_a_folder_that_cant_be_deleted_is_named_in_a_warning_with_the_reason
      lines = StringIO.new
      folder = Orchestrator::Isolation::FreshFolder.made(log: Orchestrator::Log.new(lines, "warn"))
      path = folder.path

      FileUtils.stub(:remove_entry, refused) { folder.remove }

      assert_equal("Left the folder #{path}: it couldn't be deleted (Permission denied - #{path})\n", lines.string)
    ensure
      FileUtils.remove_entry(path, true) if path
    end

    def test_a_folder_that_is_deleted_says_nothing_and_neither_does_one_deleted_before
      lines = StringIO.new
      folder = Orchestrator::Isolation::FreshFolder.made(log: Orchestrator::Log.new(lines, "warn"))
      path = folder.path

      2.times { folder.remove }

      assert_equal([false, ""], [Dir.exist?(path), lines.string])
    end

    def test_a_warning_is_a_log_message_that_the_level_can_leave_out
      lines = StringIO.new
      folder = Orchestrator::Isolation::FreshFolder.made(log: Orchestrator::Log.new(lines, "error"))
      path = folder.path

      FileUtils.stub(:remove_entry, refused) { folder.remove }

      assert_equal("", lines.string)
    ensure
      FileUtils.remove_entry(path, true) if path
    end

    # `FileUtils.remove_entry` as a file that can't be deleted makes it: a
    # forced delete leaves the folder, and one that isn't forced raises.
    private def refused
      -> (path, force = false) { force ? nil : raise(Errno::EACCES, path) }
    end

    private def hold(folder)
      held = File.join(@outside, "held")
      script = "File.write(#{held.dump}, Process.spawn(*#{LeanRuby::COMMAND.inspect}, '-e', 'sleep(30)').to_s)"
      Process.wait(start_process(*LeanRuby::COMMAND, "-e", script, err: File.join(folder.path, "held")))
      Integer(File.read(held))
    end
  end
end
