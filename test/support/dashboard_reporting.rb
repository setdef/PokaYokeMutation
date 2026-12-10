# frozen_string_literal: true

require_relative("ci_environments")
require_relative("dashboard_settings")
require_relative("report_building")
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/dashboard/delivery"
require "pym/orchestrator/reporters/dashboard/report"
require "stringio"

# What the tests of the dashboard reporter share: a stand-in for the upload, a
# reporter built on it, and a run that gives back the lines the reporter wrote
# and what it sent.
module PokaYokeMutation
  module ::DashboardReporting
    Log = Orchestrator::Log
    Reporters = Orchestrator::Reporters
    private_constant(:Log, :Reporters)

    include CIEnvironments
    include ReportBuilding

    NOT_SENT = "pym didn't send the log to the dashboard: dashboard.project, dashboard.version, or both have no " \
      "value, and pym isn't running in Travis CI, CircleCI, or GitHub Actions, which give them."
    SHOP = "https://dashboard.test/reports/shop"
    public_constant(:NOT_SENT, :SHOP)

    class Sending
      attr_reader :sent

      def initialize(answer)
        @answer = answer
        @sent = []
      end

      def call(url, body)
        @sent << [url, body]
        raise(@answer) if @answer.is_a?(Exception)

        @answer
      end
    end

    def reporter(root, env:, upload:, log:, **)
      Reporters::Dashboard::Report.new(
        config: Sample.config,
        root:,
        delivery: Reporters::Dashboard::Delivery.new(DashboardSettings.new(**), env.transform_keys(&:to_s)),
        log:,
        upload:
      )
    end

    def run_with(env: GITHUB, answer: SHOP, level: "info", events: Run.events, **options)
      stream = StringIO.new
      upload = Sending.new(answer)
      log = Log.new(stream, level)
      Sample.create do |root|
        built = reporter(root, env:, upload:, log:, **options)
        events.each { |event| built.call(event) }
      end
      [stream.string.lines.map(&:chomp), upload.sent]
    end
  end
end
