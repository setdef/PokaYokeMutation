# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/live_log/launch_page"

module PokaYokeMutation
  # Checks the page that the browser opens from a file to reach the report.
  class LiveLogLaunchPageTest < Minitest::Test
    parallelize_me!

    ADDRESS = "http://#{SharedKernel::Protocol::LiveLogLink::LOOPBACK}:52344/t0k3n/".freeze
    private_constant(:ADDRESS)

    def page
      Orchestrator::Reporters::LiveLog::LaunchPage.for(52_344, "t0k3n")
    end

    def test_it_sends_the_browser_to_the_report_at_once
      assert_includes(page, %(<meta http-equiv="refresh" content="0; url=#{ADDRESS}">))
    end

    def test_it_links_to_the_report_for_a_browser_that_follows_no_refresh
      assert_includes(page, %(<a href="#{ADDRESS}">))
    end

    def test_it_names_the_product_and_the_live_html_log
      assert_includes(page, "<title>Poka-Yoke Mutation</title>")
      assert_includes(page, ">Open the live HTML log of the verification.</a>")
    end

    def test_it_asks_the_browser_to_send_no_referrer
      assert_includes(page, '<meta name="referrer" content="no-referrer">')
    end
  end
end
