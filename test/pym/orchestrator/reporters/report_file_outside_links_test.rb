# frozen_string_literal: true

require_relative("../../../support/report_file_building")
require "fileutils"
require "pym/orchestrator/reporters/report_file"
require "tmpdir"

module PokaYokeMutation
  # Checks that ReportFile refuses a file that a symbolic link leads outside the root, and writes nothing there.
  class ReportFileOutsideLinksTest < Minitest::Test
    parallelize_me!

    include ReportFileBuilding

    def test_refuses_a_reports_folder_that_is_a_link_to_a_place_outside_the_root
      message = outside_the_root { |root, elsewhere| File.symlink(elsewhere, File.join(root, "reports")) }

      assert_equal(
        "The plain reporter won't write reports/plain.txt, because a symbolic link leads it to " \
          "\"#{File.join(@elsewhere, 'plain.txt')}\", outside the project's root. " \
          "Make the link lead inside the root, or take plain out of reporters.",
        message
      )
    end

    def test_refuses_a_report_file_that_is_a_link_to_a_file_outside_the_root
      message = outside_the_root do |root, elsewhere|
        FileUtils.mkdir_p(File.join(root, "reports"))
        File.symlink(File.join(elsewhere, "taken.txt"), File.join(root, "reports", "plain.txt"))
      end

      assert_includes(message, %(because a symbolic link leads it to "#{File.join(@elsewhere, 'taken.txt')}"))
    end

    def test_refuses_when_the_green_rabbit_test_ends_so_that_no_red_rabbit_runs_for_a_report_it_will_not_write
      message = outside_the_root(Run.events.first(2)) { |root, elsewhere| link_reports(root, elsewhere) }

      assert_includes(message, "The plain reporter won't write reports/plain.txt")
    end

    def test_refuses_a_link_that_appears_after_the_green_rabbit_test_and_writes_nothing_outside_the_root
      Dir.mktmpdir("pym-elsewhere-") do |elsewhere|
        Sample.create do |root|
          reporter = reporter(root, file_name: "reports/plain.txt")
          Run.events.first(2).each { |event| reporter.call(event) }
          link_in_place_of_the_folder(root, elsewhere)

          assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { Run.events.drop(2).each { |event| reporter.call(event) } }
          assert_empty(Dir.children(elsewhere))
        end
      end
    end

    def test_refuses_a_link_that_leads_to_a_place_outside_the_root_that_is_not_made_yet
      message = outside_the_root do |root, elsewhere|
        File.symlink(File.join(elsewhere, "later"), File.join(root, "reports"))
      end

      assert_includes(message, %(a symbolic link leads it to "#{File.join(@elsewhere, 'later', 'plain.txt')}"))
    end

    def test_makes_no_folder_outside_the_root_for_a_link_that_leads_there
      Dir.mktmpdir("pym-elsewhere-") do |elsewhere|
        Sample.create do |root|
          File.symlink(File.join(elsewhere, "later"), File.join(root, "reports"))
          reporter = reporter(root, file_name: "reports/plain.txt")
          assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { Run.events.each { |event| reporter.call(event) } }
        end

        assert_empty(Dir.children(elsewhere))
      end
    end

    # The check at the green rabbit test made the folder, so the link takes its place.
    private def link_in_place_of_the_folder(root, elsewhere)
      FileUtils.rm_rf(File.join(root, "reports"))
      link_reports(root, elsewhere)
    end

    private def link_reports(root, elsewhere)
      File.symlink(elsewhere, File.join(root, "reports"))
    end

    private def outside_the_root(events = Run.events)
      Dir.mktmpdir("pym-elsewhere-") do |elsewhere|
        @elsewhere = File.realpath(elsewhere)
        Sample.create do |root|
          yield(root, @elsewhere)
          reporter = reporter(root, file_name: "reports/plain.txt")
          error = assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { events.each { |event| reporter.call(event) } }
          return error.message
        end
      end
    end
  end
end
