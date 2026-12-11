# frozen_string_literal: true

require_relative("../../../support/report_building")
require "pym/orchestrator/reporters/whole_run"

module PokaYokeMutation
  class WholeRunTest < Minitest::Test
    parallelize_me!

    include ReportBuilding

    class Keeping < Orchestrator::Reporters::WholeRun
      attr_reader :report

      private def quoting_test_files?
        true
      end

      private def publish(report)
        @report = report
      end
    end

    def heard(root, events)
      reporter = Keeping.new(config: Sample.config, root:)
      events.each { |event| reporter.call(event) }
      reporter.report
    end

    def test_publishes_a_report_of_the_poka_yokes_the_green_rabbit_test_listed
      document = Sample.create { |root| heard(root, Run.events).to_h }

      ids = document[:testFiles][Sample::TEST_FILE][:tests].map { |each| each[:id] }

      assert_equal(Sample.poka_yokes.map(&:id), ids)
    end

    def test_publishes_a_report_of_the_results_when_the_run_completes
      document = Sample.create { |root| heard(root, Run.events).to_h }

      assert_equal(%w[1 2 3], document[:files][Sample::SOURCE_FILE][:mutants].map { |red_rabbit| red_rabbit[:id] })
    end

    def test_publishes_nothing_before_the_run_completes
      assert_nil(Sample.create { |root| heard(root, Run.events[..-2]) })
    end

    def test_publishes_nothing_for_a_run_that_ended_at_its_plan
      assert_nil(Sample.create { |root| heard(root, Run.ended_at_plan) })
    end

    def test_says_what_a_subclass_must_define_when_it_does_not
      reporter = Orchestrator::Reporters::WholeRun.new(config: Sample.config, root: ".")
      error = assert_raises(NotImplementedError) { reporter.call(Orchestrator::Events::RunCompleted.new(results: [])) }

      assert_equal("PokaYokeMutation::Orchestrator::Reporters::WholeRun must define publish", error.message)
    end

    def test_holds_each_file_as_the_run_read_it_whatever_happens_to_the_file_afterward
      edited = lambda do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "# a comment line added above\n#{Sample::SOURCE}")
        File.binwrite(File.join(root, Sample::TEST_FILE), "")
      end
      document = reported_after(edited).to_h

      assert_equal(
        [Sample::SOURCE, Sample.test_source],
        [document[:files][Sample::SOURCE_FILE][:source], document[:testFiles][Sample::TEST_FILE][:source]]
      )
    end

    def test_places_each_red_rabbit_in_the_text_the_run_read_when_the_file_goes
      removed = -> (root) { File.delete(File.join(root, Sample::SOURCE_FILE)) }
      excerpts = reported_after(removed).red_rabbits.map { |red_rabbit| red_rabbit.excerpt.original }

      assert_equal(Sample::SOURCE.lines.values_at(1, 2, 1), excerpts)
    end

    def test_places_each_red_rabbit_in_the_text_the_run_read_when_the_file_gets_shorter
      shorter = -> (root) { File.binwrite(File.join(root, Sample::SOURCE_FILE), "x\n") }
      locations = -> (change) { reported_after(change).red_rabbits.map { |red_rabbit| red_rabbit.location.start.to_h } }

      assert_equal(locations.call(-> (_root) {}), locations.call(shorter))
    end

    private def reported_after(change)
      Sample.create do |root|
        reporter = Keeping.new(config: Sample.config, root:)
        Run.events.first(2).each { |event| reporter.call(event) }
        change.call(root)
        Run.events.drop(2).each { |event| reporter.call(event) }
        reporter.report
      end
    end
  end
end
