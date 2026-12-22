# frozen_string_literal: true

require_relative("../../../support/report_file_building")
require "pym/orchestrator/reporters/report_file"

module PokaYokeMutation
  class ReportFileTest < Minitest::Test
    parallelize_me!

    include ReportFileBuilding

    def test_writes_what_its_format_makes_of_the_report
      written = Sample.create do |root|
        built = reporter(root)
        Run.events.each { |event| built.call(event) }
        File.read(File.join(root, "plain.txt"))
      end

      assert_equal("#{Sample::SOURCE_FILE} reported", written)
    end

    def test_names_the_reporter_in_what_it_refuses
      event = green_rabbit_test_in_file("test/caf\xE9_test.rb".b)
      error = Sample.create do |root|
        assert_raises(SharedKernel::Generic::UnsupportedError) { reporter(root).call(event) }
      end

      assert_equal(
        %(The plain reporter can't write the poka-yoke file "test/caf\\xE9_test.rb", because JSON holds only UTF-8 ) +
          "text and the file's name isn't. Rename the file, or take plain out of reporters.",
        error.message
      )
    end

    def test_names_a_file_that_stands_where_a_folder_of_the_path_has_to_be
      error = refused("reports/plain.txt") { |root| File.write(File.join(root, "reports"), "a file, not a folder") }

      assert_equal(
        "The plain reporter couldn't write reports/plain.txt, because reports is a file, where a folder has to be. " \
          "Move that file, or take plain out of reporters.",
        error.message
      )
    end

    def test_gives_the_systems_reason_alone_when_it_refuses_for_another_cause
      error = refused("reports") { |root| FileUtils.mkdir_p(File.join(root, "reports")) }

      assert_equal(
        "The plain reporter couldn't write reports: #{SystemCallError.new(nil, error.cause.errno).message}. " \
          "Fix that, or take plain out of reporters.",
        error.message
      )
    end

    def test_gives_the_system_error_as_the_cause_of_what_it_refuses_to_write
      error = refused("reports/plain.txt") { |root| File.write(File.join(root, "reports"), "a file, not a folder") }

      assert_kind_of(SystemCallError, error.cause)
    end

    private def refused(file_name)
      Sample.create do |root|
        yield(root)
        reporter = reporter(root, file_name:, format: -> (_) { "" })
        assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { Run.events.each { |event| reporter.call(event) } }
      end
    end
  end
end
