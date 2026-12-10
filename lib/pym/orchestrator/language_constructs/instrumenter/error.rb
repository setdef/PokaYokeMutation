# frozen_string_literal: true

require "prism"
require_relative "../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Error < StandardError
          def self.unparsable(errors, subject)
            lines = errors.map { |error| "#{error.message}, on line #{error.location.start_line}" }
            new("pym can't parse the #{subject}: #{lines.join('; ')}.")
          end

          def self.parse_worker(red_rabbits, reply, errors)
            job = placed(red_rabbits)
            fault = if reply
              "answered the request to parse #{job}, with #{reply.strip.inspect}, not a result"
            else
              "ended while it parsed #{job}"
            end
            worker_failure(fault, errors)
          end

          def self.parse_worker_silent(red_rabbits, seconds, errors)
            parsed = placed(red_rabbits)
            worker_failure("didn't answer within #{format('%g', seconds)} seconds while it parsed #{parsed}", errors)
          end

          def self.worker_failure(fault, errors)
            report = errors.empty? ? "" : "\nThe last lines it wrote to standard error:\n#{errors}"
            new("A parse worker #{fault}.#{report}")
          end
          private_class_method(:worker_failure)

          def self.placed(red_rabbits)
            "#{plain_red_rabbits(red_rabbits)}, from #{SharedKernel::Generic::ProjectPaths::FileName.shown(red_rabbits.first.file)}"
          end

          def self.plain_red_rabbits(red_rabbits)
            first, *, last = red_rabbits.map(&:id)
            last ? "red rabbits #{first} to #{last}" : "red rabbit #{first}"
          end
          private_class_method(:placed, :plain_red_rabbits)
        end
      end
    end
  end
end
