# frozen_string_literal: true

require_relative("fake_dashboard")
require "json"
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/dashboard/api_key"
require "pym/orchestrator/reporters/dashboard/failure"
require "pym/orchestrator/reporters/dashboard/upload"
require "stringio"

module PokaYokeMutation
  # What the tests of the upload need to make a request to FakeDashboard: the
  # address of a scenario with this test's name for the project, so that no other
  # test's requests are among this test's, an upload with a key, and the failure
  # that a request raises.
  module ::DashboardRequests
    KEY = "0b0d9f0c-secret"
    BODY = %({"mutationScore":42.5})
    public_constant(:KEY, :BODY)

    def url(scenario)
      "#{FakeDashboard.url(scenario)}/api/reports/#{name}/main"
    end

    def announcement
      "Sending the log to the dashboard: PUT #{url('ok')} " \
        "(#{BODY.bytesize} bytes, with a time limit of 180 seconds)."
    end

    def upload(key: KEY, log: Orchestrator::Log.new(@err = StringIO.new, "off"))
      Orchestrator::Reporters::Dashboard::Upload.new(key: Orchestrator::Reporters::Dashboard::ApiKey.new(key), log:)
    end

    def failure(address, **)
      error = assert_raises(Orchestrator::Reporters::Dashboard::Failure) { upload(**).call(address, BODY) }
      error.message
    end

    def requests(scenario)
      FakeDashboard.requests(URI(url(scenario)).path)
    end
  end
end
