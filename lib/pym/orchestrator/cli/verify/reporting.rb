# frozen_string_literal: true

require_relative("../../reporters/clear_text/report")
require_relative("../../reporters/dashboard/delivery")
require_relative("../../reporters/dashboard/report")
require_relative("../../reporters/dashboard/upload")
require_relative("../../reporters/html_report")
require_relative("../../reporters/json_report")
require_relative("../../reporters/live_log/report")
require_relative("../../reporters/live_log/session")
require_relative("../choices")
require_relative("../terminal/console")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Reporting
          def initialize(config, root, env:, log:, session:)
            @whole = { config:, root: }
            @env = env
            @log = log
            @session = session
          end

          def reporters(streams, color)
            Choices::REPORTERS.check(listed)
            available = Choices::REPORTER_NAMES.zip(every(streams, color)).to_h
            # First, so that its line comes before the progress reporter draws its bar.
            [*opened, *listed.map { |name| available[name] }]
          end

          private def config
            @whole[:config]
          end

          private def opened
            config.open_report ? [Reporters::LiveLog::Report.new(**@whole, session: @session)] : []
          end

          private def every(streams, color)
            stderr = streams.stderr
            progress = Terminal::Console.new(stderr).progress(color.enabled_for?(stderr))
            [clear_text(streams.stdout, color), progress, json, html, dashboard]
          end

          private def listed
            config.reporters.uniq
          end

          private def clear_text(stdout, color)
            painted = color.enabled_for?(stdout)
            Reporters::ClearText::Report.new(**@whole, io: stdout, color: painted)
          end

          private def json
            Reporters::JsonReport.new(**@whole)
          end

          private def html
            Reporters::HtmlReport.new(**@whole)
          end

          private def dashboard
            delivery = Reporters::Dashboard::Delivery.new(config, @env)
            upload = Reporters::Dashboard::Upload.from(@env, log: @log)
            Reporters::Dashboard::Report.new(**@whole, delivery:, log: @log, upload:)
          end
        end
      end
    end
  end
end
