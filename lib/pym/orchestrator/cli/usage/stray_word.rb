# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/project_paths/file_name")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class StrayWord < Data.define(:command, :read_as, :word, :file_flag)
          TEXT = /\Aunexpected word: (?<word>.*)\z/m
          KDL = /\.kdl\z/i
          private_constant(:TEXT, :KDL)

          def self.of(message, line, file_flag)
            # usage-lib 7.5.0 gives this refusal as text alone, with no error that
            # holds its parts.
            parts = TEXT.match(message) or return

            word = SharedKernel::Generic::ProjectPaths::FileName.shown(line.typed(parts[:word].to_s))
            new(line.typed_command, line.command, word, file_flag)
          end

          def to_s
            %(pym #{command} doesn't take the word "#{word}".#{hint})
          end

          private def hint
            return " Give stdio or socket." if read_as == "serve"

            flag = file_flag
            return "" unless flag && command == read_as && KDL.match?(word)

            " Give the configuration file as #{flag.long_name}=#{word}."
          end

          # @dynamic command, read_as, word, file_flag
        end
      end
    end
  end
end
