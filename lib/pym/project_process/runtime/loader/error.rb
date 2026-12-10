# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        class Error < StandardError
          HEADING = "Ruby loaded these instrumented files without the loader's hook, " \
            "so pym can't simulate errors in them:"
          EVALUATED = "Ruby ran the original code of these instrumented files, because code evaluated their text " \
            "with eval, instance_eval, class_eval, or module_eval, so pym can't simulate errors in them:"
          ADVICE = "Leave each of them out of scope with a pattern that starts with \"!\""
          private_constant(:ADVICE, :EVALUATED, :HEADING)

          attr_reader :files, :ahead, :evaluated

          def initialize(files, ahead, evaluated = {})
            @files = files.dup.freeze
            @ahead = ahead
            @evaluated = evaluated.dup.freeze
            super(describe)
          end

          private def describe
            [*unserved, *evaluations].join("\n")
          end

          private def unserved
            return [] if @files.empty?

            fronts = [@ahead].filter_map do |ahead|
              "#{ahead.name || ahead.inspect} defines load_iseq ahead of the hook." if ahead
            end
            [HEADING, *@files.map { |file| "  #{SharedKernel::Generic::ProjectPaths::FileName.shown(file)}" }, *fronts]
          end

          private def evaluations
            return [] if @evaluated.empty?

            file_name = SharedKernel::Generic::ProjectPaths::FileName
            places = @evaluated.map do |file, where|
              "  #{file_name.shown(file)}, evaluated at #{file_name.shown(where)}"
            end
            [EVALUATED, *places, evaluation_advice]
          end

          private def evaluation_advice
            "#{ADVICE}, or load it with load or require instead, " \
              "so that Ruby loads it through the loader's hook."
          end

          # @dynamic files, ahead, evaluated
        end
      end
    end
  end
end
