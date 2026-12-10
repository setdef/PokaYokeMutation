# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/project_paths/file_name")
require "did_you_mean"
require_relative("../choice")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class OutsideChoices < Data.define(:flag, :value, :choices)
          TEXT = /\AInvalid choice for option (?<flag>\S+): (?<value>.*), expected one of (?<choices>.*)\z/m
          private_constant(:TEXT)

          def self.of(message, line)
            # usage-lib 7.5.0 gives this refusal as text alone, with no error that
            # holds its parts.
            parts = TEXT.match(message) or return

            new(
              "--#{parts[:flag]}",
              SharedKernel::Generic::ProjectPaths::FileName.shown(line.typed(parts[:value].to_s)),
              parts[:choices].to_s.split(", ")
            )
          end

          def to_s
            %(#{flag} is "#{value}", but pym takes only #{Choice.listed(choices, 'or')} for it.#{hint})
          end

          private def hint
            nearest = DidYouMean::SpellChecker.new(dictionary: choices).correct(value).first
            nearest && %( Did you mean "#{nearest}"?)
          end

          # @dynamic flag, value, choices
        end
      end
    end
  end
end
