# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/project_paths/file_name"
require_relative "inline_executor"
require_relative "outcome"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        class RunnableMethod
          attr_reader :poka_yoke

          def initialize(klass, name, poka_yoke)
            @klass = klass
            @name = name
            @poka_yoke = poka_yoke
            @filter = /\A#{Regexp.escape(name)}\z/
          end

          def located
            file = poka_yoke.file
            return self unless file

            self.class.new(@klass, @name, poka_yoke.with(id: "#{poka_yoke.id} [#{SharedKernel::Generic::ProjectPaths::FileName.shown(file)}]"))
          end

          def run(observer)
            observer.poka_yoke_started(poka_yoke)
            result = run_in_minitest
            observer.poka_yoke_finished(result)
            result
          end

          private def run_in_minitest
            outcome = Outcome.new(@name)
            # run_suite runs the class's suite hooks as Minitest's own run does,
            # and the filter keeps it to this one method of the class.
            InlineExecutor.around { @klass.run_suite(outcome, include: @filter) }
            outcome.result(poka_yoke)
          end

          # @dynamic poka_yoke
        end
      end
    end
  end
end
