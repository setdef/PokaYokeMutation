# frozen_string_literal: true

require_relative "../events"
require_relative "mutation_report"
require_relative "read_texts"
require_relative "test_sources"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class WholeRun
        def initialize(config:, root:)
          @config = config
          @test_sources = TestSources.new(root)
          @poka_yokes = Array(nil)
          @read = ReadTexts.none
        end

        def call(event)
          case event
          when Events::SourcesRead then @read = @read.with(texts: event.texts)
          when Events::GreenRabbitTestCompleted then listed(event.result.results.map(&:poka_yoke))
          when Events::RunCompleted then finish(event.results)
          end
        end

        private def listed(poka_yokes)
          @poka_yokes = poka_yokes
          @read = @read.with(test_texts: quoting_test_files? ? @test_sources.read(poka_yokes) : Hash(nil))
        end

        private def texts
          @read.texts
        end

        private def quoting_test_files?
          false
        end

        private def finish(results)
          publish(report_of(results))
        end

        private def report_of(results)
          MutationReport.new(
            config: @config,
            poka_yokes: @poka_yokes,
            results:,
            texts: @read.texts,
            test_texts: @read.test_texts
          )
        end

        private def publish(_report)
          raise(NotImplementedError, "#{self.class} must define publish")
        end
      end
    end
  end
end
