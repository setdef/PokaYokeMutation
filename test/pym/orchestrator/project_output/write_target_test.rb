# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/project_output/write_target"
require "tmpdir"

module PokaYokeMutation
  # Checks that Orchestrator::ProjectOutput::WriteTarget finds where a write to a path would land, for a path
  # that doesn't exist yet and for symbolic links on the way to it.
  class WriteTargetTest < Minitest::Test
    parallelize_me!

    def setup
      @folder = File.realpath(Dir.mktmpdir("pym-write-target-"))
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def target(*names)
      Orchestrator::ProjectOutput::WriteTarget.new(File.join(@folder, *names)).to_s
    end

    def test_a_file_that_exists_lands_on_itself
      File.write(File.join(@folder, "a.txt"), "")

      assert_equal(File.join(@folder, "a.txt"), target("a.txt"))
    end

    def test_a_file_in_folders_that_do_not_exist_lands_in_them
      assert_equal(File.join(@folder, "reports", "mutation", "m.json"), target("reports", "mutation", "m.json"))
    end

    def test_a_link_to_a_folder_leads_to_the_folder
      FileUtils.mkdir_p(File.join(@folder, "real"))
      File.symlink(File.join(@folder, "real"), File.join(@folder, "reports"))

      assert_equal(File.join(@folder, "real", "m.json"), target("reports", "m.json"))
    end

    def test_a_link_to_a_folder_that_does_not_exist_leads_to_where_the_folder_would_be
      File.symlink(File.join(@folder, "later", "deeper"), File.join(@folder, "reports"))

      assert_equal(File.join(@folder, "later", "deeper", "m.json"), target("reports", "m.json"))
    end

    def test_a_link_to_a_file_that_does_not_exist_leads_to_where_the_file_would_be
      File.symlink(File.join(@folder, "elsewhere", "m.json"), File.join(@folder, "m.json"))

      assert_equal(File.join(@folder, "elsewhere", "m.json"), target("m.json"))
    end

    def test_a_chain_of_links_to_nothing_leads_to_the_end_of_the_chain
      File.symlink(File.join(@folder, "second"), File.join(@folder, "first"))
      File.symlink("third", File.join(@folder, "second"))

      assert_equal(File.join(@folder, "third"), target("first"))
    end

    def test_links_that_lead_back_to_themselves_raise_the_error_for_too_many_links
      File.symlink(File.join(@folder, "again"), File.join(@folder, "once"))
      File.symlink(File.join(@folder, "once"), File.join(@folder, "again"))

      assert_raises(Errno::ELOOP) { target("once") }
    end

    def test_a_link_that_leads_back_to_itself_through_a_folder_that_does_not_exist_raises_the_same_error
      File.symlink("missing/../loop", File.join(@folder, "loop"))

      assert_raises(Errno::ELOOP) { target("loop") }
    end
  end
end
