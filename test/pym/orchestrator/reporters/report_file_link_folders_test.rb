# frozen_string_literal: true

require_relative("../../../support/report_file_building")
require "fileutils"
require "minitest/mock"
require "pym/orchestrator/reporters/report_file"
require "tmpdir"

module PokaYokeMutation
  # Checks that ReportFile makes the folders that a symbolic link inside the
  # root leads to, and refuses a link that changes while it makes them.
  #
  # This class runs serially because its tests replace `FileUtils.mkdir_p`, which every thread shares.
  class ReportFileLinkFoldersTest < Minitest::Test
    include ReportFileBuilding

    def test_a_link_to_a_place_inside_the_root_is_no_reason_to_refuse
      written = Sample.create do |root|
        FileUtils.mkdir_p(File.join(root, "kept"))
        File.symlink(File.join(root, "kept"), File.join(root, "reports"))
        built = reporter(root, file_name: "reports/plain.txt")
        Run.events.each { |event| built.call(event) }
        File.read(File.join(root, "kept", "plain.txt"))
      end

      assert_equal("#{Sample::SOURCE_FILE} reported", written)
    end

    def test_makes_the_folders_that_a_link_to_a_place_inside_the_root_not_made_yet_leads_to
      written = Sample.create do |root|
        File.symlink(File.join(root, "later", "deeper"), File.join(root, "reports"))
        built = reporter(root, file_name: "reports/plain.txt")
        Run.events.each { |event| built.call(event) }
        File.read(File.join(root, "later", "deeper", "plain.txt"))
      end

      assert_equal("#{Sample::SOURCE_FILE} reported", written)
    end

    def test_makes_the_folders_that_a_link_in_a_folder_below_reports_leads_to
      written = Sample.create do |root|
        FileUtils.mkdir_p(File.join(root, "reports"))
        File.symlink(File.join(root, "later"), File.join(root, "reports", "mutation"))
        built = reporter(root, file_name: "reports/mutation/plain.txt")
        Run.events.each { |event| built.call(event) }
        File.read(File.join(root, "later", "plain.txt"))
      end

      assert_equal("#{Sample::SOURCE_FILE} reported", written)
    end

    def test_refuses_a_link_that_leads_somewhere_else_inside_the_root_once_its_folders_are_made
      Sample.create do |root|
        File.symlink(File.join(root, "later"), File.join(root, "reports"))
        FileUtils.mkdir_p(File.join(root, "other"))
        error = refused_after_making_folders(root) do
          File.symlink(File.join(root, "other"), File.join(root, "reports"))
        end

        assert_includes(error.message, "because a symbolic link on the way to it changed while the reporter made")
        assert_empty(Dir.children(File.join(root, "other")))
      end
    end

    def test_refuses_a_link_that_leads_outside_the_root_once_its_folders_are_made
      Dir.mktmpdir("pym-elsewhere-") do |elsewhere|
        Sample.create do |root|
          File.symlink(File.join(root, "later"), File.join(root, "reports"))
          error = refused_after_making_folders(root) { File.symlink(elsewhere, File.join(root, "reports")) }

          assert_includes(error.message, "because a symbolic link leads it to")
        end

        assert_empty(Dir.children(elsewhere))
      end
    end

    private def refused_after_making_folders(root)
      made = FileUtils.method(:mkdir_p)
      swap = lambda do |*arguments|
        made.call(*arguments)
        File.delete(File.join(root, "reports"))
        yield
      end
      reporter = reporter(root, file_name: "reports/plain.txt")

      FileUtils.stub(:mkdir_p, swap) do
        assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { Run.events.each { |event| reporter.call(event) } }
      end
    end
  end
end
