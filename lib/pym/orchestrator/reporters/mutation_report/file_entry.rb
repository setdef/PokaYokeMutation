# frozen_string_literal: true

require_relative "red_rabbit_entry"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class MutationReport
        class FileEntry
          attr_reader :red_rabbits

          def initialize(file, results)
            @file = file
            @red_rabbits = results.map { |result| RedRabbitEntry.new(result, file) }
          end

          def path
            @file.name
          end

          def statuses
            @red_rabbits.map(&:status)
          end

          def red_rabbit_count
            @red_rabbits.size
          end

          def pair
            [path, to_h]
          end

          def poka_yokes_completed
            @red_rabbits.sum(&:poka_yokes_completed)
          end

          def to_h
            { language: @file.language, source: @file.source, mutants: @red_rabbits.map(&:to_h) }
          end

          # @dynamic red_rabbits
        end
      end
    end
  end
end
