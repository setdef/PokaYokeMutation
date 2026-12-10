# frozen_string_literal: true

require_relative("../../../support/report_building")
require "fileutils"
require "pym/orchestrator/reporters/json_report"
require_relative("../../../support/testing/reporter_contract")
require "pym/shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  # The report goes to the file that StrykerJS writes it to.
  class JsonReportTest < Minitest::Test
    parallelize_me!

    include Testing::ReporterContract
    include ReportBuilding

    REPORT_PATH = File.join("reports", "mutation", "mutation.json")
    private_constant(:REPORT_PATH)

    def reporter_under_test(config, root)
      Orchestrator::Reporters::JsonReport.new(config:, root:)
    end

    def written(root, events)
      reporter = reporter_under_test(Sample.config, root)
      events.each { |event| reporter.call(event) }
      path = File.join(root, REPORT_PATH)
      File.exist?(path) ? JSON.parse(File.read(path)) : nil
    end

    def test_writes_a_report_that_validates_against_the_schema_when_the_run_completes
      Sample.create { |root| assert_valid_report(written(root, Run.events)) }
    end

    def test_writes_the_report_of_the_results_and_the_poka_yokes_it_heard
      document = Sample.create { |root| written(root, Run.events) }

      assert_equal(
        [%w[1 2 3], [Sample::LABEL_TEST, Sample::RATE_TEST]],
        [ids(document, "files", Sample::SOURCE_FILE, "mutants"), ids(document, "testFiles", Sample::TEST_FILE, "tests")]
      )
    end

    def test_writes_nothing_before_the_run_completes
      assert_nil(Sample.create { |root| written(root, Run.events[..-2]) })
    end

    def test_replaces_the_report_of_an_earlier_run
      Sample.create do |root|
        path = File.join(root, REPORT_PATH)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, "an earlier report")

        assert_valid_report(written(root, [Orchestrator::Events::RunCompleted.new(results: [])]))
      end
    end

    def green_rabbit_test_in(*files)
      base = Sample.green_rabbit_test_completed.result
      results = base.results.each_with_index.map do |result, index|
        result.with(poka_yoke: result.poka_yoke.with(file: files[index]))
      end
      Orchestrator::Events::GreenRabbitTestCompleted.new(result: base.with(results:))
    end

    # A test file's name can hold bytes that aren't valid UTF-8, and a JSON text
    # holds only Unicode, so `pym` stops as soon as the green rabbit test lists
    # such a file, before any red rabbit runs through the poka-yokes.
    def test_refuses_a_test_file_whose_name_is_not_utf8_when_the_green_rabbit_test_lists_it
      event = green_rabbit_test_in("test/a_test.rb", "test/caf\xE9_test.rb".b)
      error = Sample.create do |root|
        assert_raises(SharedKernel::Generic::UnsupportedError) { reporter_under_test(Sample.config, root).call(event) }
      end

      assert_equal(
        %(The json reporter can't write the poka-yoke file "test/caf\\xE9_test.rb", because JSON holds only UTF-8 ) +
          "text and the file's name isn't. Rename the file, or take json out of reporters.",
        error.message
      )
    end

    def test_spells_a_newline_and_a_backslash_in_the_name_of_a_test_file_as_shown
      event = green_rabbit_test_in("test/a_test.rb", "test/caf\xE9\n\\x_test.rb".b)
      error = Sample.create do |root|
        assert_raises(SharedKernel::Generic::UnsupportedError) { reporter_under_test(Sample.config, root).call(event) }
      end

      assert_includes(error.message, %(the poka-yoke file "test/caf\\xE9\\x0A\\\\x_test.rb", because))
    end

    def test_takes_a_test_file_whose_name_is_valid_utf8_and_a_poka_yoke_with_no_file
      document = Sample.create do |root|
        File.binwrite(File.join(root, "test", "café_test.rb"), "")
        events = [green_rabbit_test_in("test/café_test.rb", nil), Orchestrator::Events::RunCompleted.new(results: [])]
        written(root, events)
      end

      assert_equal(["test/café_test.rb", ""], document["testFiles"].keys)
    end

    def ids(document, *path)
      document.dig(*path).map { |entry| entry["id"] }
    end
  end
end
