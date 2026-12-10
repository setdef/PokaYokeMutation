# frozen_string_literal: true

require_relative("../../reporters/clear_text/report")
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
          def initialize(config, root, dashboard, session)
            @config = config
            @root = root
            @dashboard = dashboard
            @session = session
          end

          def reporters(streams, color)
            Choices::REPORTERS.check(listed)
            available = Choices::REPORTER_NAMES.zip(every(streams, color)).to_h
            # First, so that its line comes before the progress reporter draws its bar.
            [*opened, *listed.map { |name| available[name] }]
          end

          private def opened
            @config.open_report ? [Reporters::LiveLog::Report.new(config: @config, root: @root, session: @session)] : []
          end

          private def every(streams, color)
            stderr = streams.stderr
            progress = Terminal::Console.new(stderr).progress(color.enabled_for?(stderr))
            [clear_text(streams.stdout, color), progress, json, html, @dashboard]
          end

          private def listed
            @config.reporters.uniq
          end

          private def clear_text(stdout, color)
            painted = color.enabled_for?(stdout)
            Reporters::ClearText::Report.new(config: @config, root: @root, io: stdout, color: painted)
          end

          private def json
            Reporters::JsonReport.new(config: @config, root: @root)
          end

          private def html
            Reporters::HtmlReport.new(config: @config, root: @root)
          end
        end
      end
    end
  end
end
