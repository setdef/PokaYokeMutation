# frozen_string_literal: true

require_relative("../report_schema")
require "json"
require "pym/orchestrator/reporters/mutation_report"
require "pym/orchestrator/reporters/test_sources"
require_relative("testing/reporter_contract/sample_run")

module PokaYokeMutation
  # Builds the report of a run of the sample project, for the tests of the
  # report and of the reporters that write it.
  module ::ReportBuilding
    include ReportSchema

    Sample = Testing::ReporterContract::SampleProject
    Run = Testing::ReporterContract::SampleRun
    public_constant(:Sample, :Run)

    def build(root, results, poka_yokes: nil, **)
      poka_yokes ||= Sample.poka_yokes
      Orchestrator::Reporters::MutationReport.new(
        config: Sample.config(**),
        poka_yokes:,
        results:,
        texts: Sample.texts_of(root, results),
        test_texts: Orchestrator::Reporters::TestSources.new(root).read(poka_yokes)
      )
    end

    def report_json(**)
      Sample.create do |root|
        JSON.generate(build(root, block_given? ? yield : [], **).to_h)
      end
    end

    def report(**, &)
      JSON.parse(report_json(**, &), symbolize_names: true)
    end

    def report_of_one_red_rabbit(root, file, offset)
      red_rabbit = SharedKernel::Verification::RedRabbit.new(
        id: 1,
        file:,
        construct_name: "ArithmeticOperator",
        start_offset: offset,
        end_offset: offset + 1,
        replacement: "-"
      )
      build(root, [Run.falsely_accepted.with(red_rabbit:)], poka_yokes: []).to_h
    end

    def green_rabbit_test_in_file(file)
      base = Sample.green_rabbit_test_completed.result
      first = base.results.first
      moved = first.with(poka_yoke: first.poka_yoke.with(file:))
      Orchestrator::Events::GreenRabbitTestCompleted.new(result: base.with(results: [moved]))
    end

    def red_rabbits_of(document)
      document[:files][Sample::SOURCE_FILE.to_sym][:mutants]
    end
  end
end
