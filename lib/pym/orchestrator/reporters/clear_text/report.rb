# frozen_string_literal: true

require_relative "../ink"
require_relative "../whole_run"
require_relative "minimum_reading"
require_relative "summary"
require_relative "whole_reading"
require_relative "zone_style"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class Report < WholeRun
          def initialize(config:, root:, io:, color:)
            super(config:, root:)
            @io = io
            @ink = Ink.new(enabled: color)
            @zones = ZoneStyle.new(yellow: config.zone_yellow, red: config.zone_red)
          end

          def call(event)
            event.is_a?(Events::RunEndedAtPlan) ? publish_so_far(report_of(event.results)) : super
          end

          private def publish_so_far(report)
            write(report, MinimumReading.new(report, @ink))
          end

          private def publish(report)
            write(report, WholeReading.new(report, zones: @zones, ink: @ink))
          end

          private def write(report, reading)
            @io.write(Summary.new(report, reading, @ink).to_s)
          end
        end
      end
    end
  end
end
