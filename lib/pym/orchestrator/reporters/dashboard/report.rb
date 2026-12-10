# frozen_string_literal: true

require "English"
require_relative("../../events")
require_relative("../json_names")
require_relative("../whole_run")
require_relative("delivery")
require_relative("failure")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Report < WholeRun
          NOT_SENT = "pym didn't send the log to the dashboard: dashboard.project, dashboard.version, or both have " \
            "no value, and pym isn't running in Travis CI, CircleCI, or GitHub Actions, which give them."
          private_constant(:NOT_SENT)

          def initialize(config:, root:, delivery:, log:, upload:)
            super(config:, root:)
            @delivery = delivery
            @log = log
            @upload = upload
            @json_names = JsonNames.new("dashboard")
          end

          def call(event)
            if event.is_a?(Events::GreenRabbitTestCompleted) && @delivery.full?
              @json_names.refuse_in(event.result.results)
            end
            super
          end

          private def quoting_test_files?
            @delivery.full?
          end

          private def publish(report)
            url = @delivery.url
            return @log.warn(NOT_SENT) unless url

            @log.puts("Log available at: #{@upload.call(url, @delivery.body(report))}")
          rescue Failure
            @log.puts("pym couldn't send the log to the dashboard. #{$ERROR_INFO}")
          end
        end
      end
    end
  end
end
