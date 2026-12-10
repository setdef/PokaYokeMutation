# frozen_string_literal: true

require_relative("../../../support/report_building")
require "fileutils"
require "pym/orchestrator/reporters/html_report"
require_relative("../../../support/testing/reporter_contract")
require "pym/shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  # The report goes to the file that StrykerJS writes it to.
  class HtmlReportTest < Minitest::Test
    parallelize_me!

    include Testing::ReporterContract
    include ReportBuilding

    EMBEDDED = %r{\.report = (.*);\n</script>\n</body>}m
    HOSTILE = "# </script><!-- <script> &amp;   -->\n"
    COMPONENT = File.expand_path("../../../../lib/pym/orchestrator/reporters/mutation-test-elements.js", __dir__)
    REPORT_PATH = File.join("reports", "mutation", "mutation.html")
    private_constant(:EMBEDDED, :HOSTILE, :COMPONENT, :REPORT_PATH)

    def reporter_under_test(config, root)
      Orchestrator::Reporters::HtmlReport.new(config:, root:)
    end

    def written(root, events)
      reporter = reporter_under_test(Sample.config, root)
      events.each { |event| reporter.call(event) }
      path = File.join(root, REPORT_PATH)
      File.exist?(path) ? File.read(path, encoding: Encoding::UTF_8) : nil
    end

    def embedded(page)
      JSON.parse(page[EMBEDDED, 1])
    end

    def test_writes_a_page_whose_report_validates_against_the_schema_when_the_run_completes
      Sample.create { |root| assert_valid_report(embedded(written(root, Run.events))) }
    end

    def test_writes_the_report_of_the_results_and_the_poka_yokes_it_heard
      document = Sample.create { |root| embedded(written(root, Run.events)) }

      assert_equal(
        [%w[1 2 3], [Sample::LABEL_TEST, Sample::RATE_TEST]],
        [ids(document, "files", Sample::SOURCE_FILE, "mutants"), ids(document, "testFiles", Sample::TEST_FILE, "tests")]
      )
    end

    def test_holds_the_component_that_shows_the_report
      page = Sample.create { |root| written(root, Run.events) }

      assert_includes(page, File.read(COMPONENT, encoding: Encoding::UTF_8))
      assert_includes(page, "<mutation-test-report-app")
    end

    def test_writes_nothing_before_the_run_completes
      assert_nil(Sample.create { |root| written(root, Run.events[..-2]) })
    end

    def test_replaces_the_page_of_an_earlier_run
      Sample.create do |root|
        path = File.join(root, REPORT_PATH)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, "an earlier page")

        assert_valid_report(embedded(written(root, Run.events)))
      end
    end

    # Source text can hold what ends a script element or starts a comment inside
    # one, and the page must hold it as text of the report and nothing else.
    def test_holds_source_text_that_would_end_the_script_as_text_of_the_report
      read = Orchestrator::Events::SourcesRead.new(texts: { Sample::SOURCE_FILE => Sample::SOURCE + HOSTILE })
      page, source = Sample.create do |root|
        page = written(root, [read, *Run.events.drop(1)])
        [page, embedded(page).dig("files", Sample::SOURCE_FILE, "source")]
      end

      assert_equal(Sample::SOURCE + HOSTILE, source)
      assert_equal(2, page.scan("</script>").size)
      refute_includes(page[EMBEDDED, 1], "<")
    end

    def test_leaves_no_script_in_the_component_that_could_end_its_own_element
      bundle = File.read(COMPONENT, encoding: Encoding::UTF_8)

      refute_match(%r{</?script}i, bundle)
    end

    def test_refuses_a_test_file_whose_name_is_not_utf8_and_names_itself
      event = green_rabbit_test_in_file("test/caf\xE9_test.rb".b)
      error = Sample.create do |root|
        assert_raises(SharedKernel::Generic::UnsupportedError) { reporter_under_test(Sample.config, root).call(event) }
      end

      assert_includes(
        error.message,
        %(The html reporter can't write the poka-yoke file "test/caf\\xE9_test.rb", because)
      )
    end

    def ids(document, *path)
      document.dig(*path).map { |entry| entry["id"] }
    end
  end
end
