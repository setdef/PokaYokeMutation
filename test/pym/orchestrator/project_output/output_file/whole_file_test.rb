# frozen_string_literal: true

require_relative("../../../../support/refused_new_files")
require_relative("../../../../test_helper")
require "fileutils"
require "minitest/mock"
require "pym/orchestrator/project_output/output_file/whole_file"
require "securerandom"
require "tmpdir"

module PokaYokeMutation
  # Checks how a file is replaced whole: the content goes into a new file in
  # the same folder, which takes the old file's place, and no signal leaves the
  # new file behind.
  #
  # This class runs serially because its tests replace `File.rename`, `FileUtils.rm_f`, `SecureRandom.hex` and
  # `File.open`, which every thread shares.
  class WholeFileTest < Minitest::Test
    include RefusedNewFiles

    def setup
      @folder = Dir.mktmpdir("pym-whole-file-")
      @path = File.join(@folder, "stored.json")
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def names
      Dir.children(@folder).sort
    end

    # The new file that a write names, as the write renames it.
    def renamed
      names = []
      File.stub(:rename, -> (fresh, _path) { names << fresh }) { Orchestrator::ProjectOutput::OutputFile::WholeFile.write(@path, "a") }
      names
    end

    def test_the_new_file_is_in_the_folder_of_the_file_that_it_replaces_and_has_a_name_of_its_own_each_time
      first, second = renamed + renamed

      assert_equal([[@folder, @folder], false], [[first, second].map { |name| File.dirname(name) }, first == second])
    end

    # Simulates a run that a KILL ended, which leaves its new file.
    def leave_the_new_file
      File.stub(:rename, -> (*) { raise(Errno::EACCES, "rename") }) do
        FileUtils.stub(:rm_f, nil) { assert_raises(Errno::EACCES) { Orchestrator::ProjectOutput::OutputFile::WholeFile.write(@path, "left") } }
      end
    end

    def test_a_new_file_that_a_run_left_behind_does_not_stop_the_next_write
      leave_the_new_file
      Orchestrator::ProjectOutput::OutputFile::WholeFile.write(@path, "whole")

      assert_equal("whole", File.read(@path))
    end

    def test_a_file_that_already_has_the_name_of_the_new_file_is_never_written_into
      SecureRandom.stub(:hex, "same") do
        leave_the_new_file

        assert_raises(Errno::EEXIST) { Orchestrator::ProjectOutput::OutputFile::WholeFile.write(@path, "whole") }
      end
    end

    def test_the_content_is_written_byte_for_byte
      Orchestrator::ProjectOutput::OutputFile::WholeFile.write(@path, "a\nb\xE9".b)

      assert_equal("a\nb\xE9".b, File.binread(@path))
    end

    def test_a_check_that_the_system_refuses_raises_the_systems_error
      refusing_new_files { assert_raises(Errno::EACCES) { Orchestrator::ProjectOutput::OutputFile::WholeFile.check(@path) } }
    end

    def test_a_check_leaves_no_file_and_does_not_make_the_file_that_a_write_would
      Orchestrator::ProjectOutput::OutputFile::WholeFile.check(@path)

      assert_empty(names)
    end

    # Deletes the file once the signal has come, as when a signal comes while
    # the deletion goes on.
    def signalled_delete
      delete = FileUtils.method(:rm_f)
      lambda do |name|
        Thread.current.raise(Interrupt)
        delete.call(name)
      end
    end

    def test_a_signal_that_comes_while_the_new_file_is_deleted_waits_until_it_is_gone
      FileUtils.stub(:rm_f, signalled_delete) do
        File.stub(:rename, -> (*) { raise(Errno::EACCES, "rename") }) do
          assert_raises(Interrupt) { Orchestrator::ProjectOutput::OutputFile::WholeFile.write(@path, "a") }
        end
      end

      assert_empty(names)
    end
  end
end
