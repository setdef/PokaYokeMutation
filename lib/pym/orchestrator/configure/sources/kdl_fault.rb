# frozen_string_literal: true

require_relative("text_place")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlFault
          KDL1_WORDS = %w[true false null].freeze
          private_constant(:KDL1_WORDS)

          def self.of(error)
            diagnostic, = error.diagnostics
            message = error.message
            diagnostic ? new(error.input, diagnostic, message).to_s : "isn't valid KDL: #{message}."
          end

          def initialize(input, diagnostic, fallback)
            @input = input
            @span = diagnostic.span
            @message = diagnostic.message || fallback
            @help = diagnostic.help
          end

          def to_s
            "isn't valid KDL #{TextPlace.new(@input, @span.begin)}: #{@message}.#{hint}"
          end

          private def hint
            word = @input.byteslice(@span)
            return " Write it ##{word}, as KDL 2 does." if KDL1_WORDS.include?(word)

            help = @help
            " #{help}" if help
          end
        end
      end
    end
  end
end
