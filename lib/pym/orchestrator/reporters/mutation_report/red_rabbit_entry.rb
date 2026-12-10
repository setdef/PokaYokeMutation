# frozen_string_literal: true

require_relative "../../report_schema/red_rabbit_document"
require_relative "../red_rabbit_excerpt"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class MutationReport
        class RedRabbitEntry
          MISSES = %w[FalselyAccepted NoControls].freeze
          private_constant(:MISSES)

          def initialize(result, file)
            @result = result
            @file = file
          end

          def display_path
            @file.display_name
          end

          def status
            @result.status
          end

          def falsely_accepted?
            status == "FalselyAccepted"
          end

          def missed?
            MISSES.include?(status)
          end

          def construct_name
            red_rabbit.construct_name
          end

          def location
            @file.location(red_rabbit.start_offset, red_rabbit.end_offset)
          end

          def excerpt
            RedRabbitExcerpt.new(@file.source, location, red_rabbit.replacement)
          end

          def controls
            @result.controls
          end

          def rejected_by
            @result.rejected_by
          end

          def static?
            @result.static
          end

          def poka_yokes_completed
            @result.poka_yokes_completed || 0
          end

          def to_h
            ReportSchema::RedRabbitDocument.new(@result, location).to_h
          end

          private def red_rabbit
            @result.red_rabbit
          end
        end
      end
    end
  end
end
