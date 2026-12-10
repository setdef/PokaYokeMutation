# frozen_string_literal: true

require_relative "poka_yokes_ran"
require_relative "red_rabbit_text"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class Misses
          def initialize(poka_yoke_names, ink)
            @poka_yoke_names = poka_yoke_names
            @ink = ink
          end

          def lines(files)
            files.flat_map { |file| file_lines(file) }
          end

          private def file_lines(file)
            file.red_rabbits.select(&:missed?).flat_map { |red_rabbit| text(red_rabbit) }
          end

          private def text(red_rabbit)
            RedRabbitText.new(red_rabbit, PokaYokesRan.new(red_rabbit, @poka_yoke_names), @ink).lines
          end
        end
      end
    end
  end
end
