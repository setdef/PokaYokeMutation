# frozen_string_literal: true

require "English"
require_relative "../../../shared_kernel/generic/project_paths/file_name"
require_relative "candidate"
require_relative "patterns/unreadable"
require_relative "traversal"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Search
          def initialize(result, file, simulated_errors, log)
            raise(ArgumentError, "pym can't parse #{file}, so it can't simulate errors in it") unless result.success?

            @tree = result.value
            @file = file
            @simulated_errors = simulated_errors
            @log = log
          end

          def candidates
            @simulated_errors.flat_map { |construct_errors| Candidate.in_order(candidates_of(construct_errors)) }
          end

          private def candidates_of(construct_errors)
            # @type var found: Array[Candidate]
            found = []
            Traversal.new(@tree).each do |node, ancestors|
              found.concat(candidates_at(construct_errors, node, ancestors))
            end
            found
          end

          private def candidates_at(construct_errors, node, ancestors)
            Candidate.at(construct_errors, node, ancestors)
          rescue Patterns::Unreadable
            # StrykerJS writes this warning with console.error, past its logger, so
            # it isn't a log message.
            shown = SharedKernel::Generic::ProjectPaths::FileName.shown(@file)
            @log.puts("#{shown}:#{node.location.start_line}: warning: #{$ERROR_INFO}")
            []
          end
        end
      end
    end
  end
end
