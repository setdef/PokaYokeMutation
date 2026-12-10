# frozen_string_literal: true

require_relative("../../../support/report_building")
require "pym/orchestrator/reporters/html_page"

module PokaYokeMutation
  # Checks the attribute that tells the page where a server sends the events
  # that update its report.
  class HtmlPageTest < Minitest::Test
    parallelize_me!

    include ReportBuilding

    def page(**)
      Sample.create { |root| Orchestrator::Reporters::HtmlPage.new(**).call(build(root, [])) }
    end

    def test_a_page_with_events_names_their_address_in_the_sse_attribute
      assert_includes(
        page(events: "events"),
        '<mutation-test-report-app title-postfix="Poka-Yoke Mutation" sse="events">'
      )
    end

    def test_the_address_is_written_as_an_attribute_s_value_holds_it
      assert_includes(page(events: %(a"b<&)), 'sse="a&quot;b&lt;&amp;"')
    end

    def test_a_browser_without_custom_elements_shows_what_the_reader_needs
      assert_includes(
        page,
        "To read this log, you need a browser that supports custom elements, such as a current Chrome, Firefox, " \
          "or Safari."
      )
    end

    def test_a_page_without_events_has_no_sse_attribute
      refute_includes(page, "sse=")
    end
  end
end
