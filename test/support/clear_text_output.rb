# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/reporters/clear_text/report"
require "stringio"
require_relative("testing/reporter_contract/sample_run")

module PokaYokeMutation
  # Runs the clear-text reporter on the events of a sample run and gives the text
  # it wrote.
  module ::ClearTextOutput
    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    private_constant(:PokaYokeResult)

    Sample = Testing::ReporterContract::SampleProject
    Run = Testing::ReporterContract::SampleRun
    public_constant(:Sample, :Run)

    # The line of the sample source that the sample red rabbits change.
    LINE = Sample::SOURCE.lines[1].chomp
    public_constant(:LINE)

    def written(color: false, config: Sample.config)
      Sample.create do |root|
        io = StringIO.new
        reporter = Orchestrator::Reporters::ClearText::Report.new(config:, root:, io:, color:)
        events = yield(root)
        reporter.call(sources_read(root, events))
        events.each { |event| reporter.call(event) }
        io.string
      end
    end

    def sources_read(root, events)
      completed = events.grep(Orchestrator::Events::RunCompleted)
      results = [*completed, *events.grep(Orchestrator::Events::RunEndedAtPlan)].flat_map(&:results)
      Orchestrator::Events::SourcesRead.new(texts: Sample.texts_of(root, results))
    end

    def green_rabbit_test_of(poka_yokes)
      results = poka_yokes.map do |each|
        PokaYokeResult.new(poka_yoke: each, status: "passed", failure_message: nil, duration_ms: 1.0)
      end
      Orchestrator::Events::GreenRabbitTestCompleted.new(
        result: SharedKernel::Verification::GreenRabbitTestResult.new(
          results:, buckets: {}, static_bucket: Array.new(0, 0), files_loaded_in_poka_yokes: %w[], duration_ms: 2.0
        )
      )
    end

    def completed(*results)
      [Orchestrator::Events::RunCompleted.new(results:)]
    end

    def column_of(text)
      (LINE[0, LINE.index(text)].encode("UTF-16LE").bytesize / 2) + 1
    end
  end
end
