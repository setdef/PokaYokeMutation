# frozen_string_literal: true

require_relative "reporter_contract/aborted_run"
require_relative "reporter_contract/sample_run"

module PokaYokeMutation
  module Testing
    # The tests that every adapter of the `PokaYokeMutation::Orchestrator::_Reporter` port passes. A test
    # class includes it and defines `reporter_under_test(config, root)`, the
    # adapter built to report on the project in `root`. A reporter that writes text
    # takes its stream from the test class, so a test can read it.
    #
    # Each test builds a `SampleProject`, gives the adapter the events of a run, and
    # checks that the adapter takes them without raising and leaves the project's
    # source and test files as they were. The verifications are a complete one, one
    # that stopped before its last result, one of zero red rabbits, one that ended at
    # its plan, and one with a result of every status.
    module ReporterContract
      def test_hears_every_event_of_a_run_and_changes_no_file_of_the_project
        SampleProject.create { |root| assert_hears_without_changing(root, SampleRun.events) }
      end

      def test_hears_a_run_that_stopped_before_its_last_result
        SampleProject.create { |root| assert_hears_without_changing(root, AbortedRun.events) }
      end

      def test_hears_a_run_that_found_no_red_rabbits
        SampleProject.create { |root| assert_hears_without_changing(root, SampleRun.without_red_rabbits) }
      end

      def test_hears_a_run_that_ended_at_its_plan
        SampleProject.create { |root| assert_hears_without_changing(root, SampleRun.ended_at_plan) }
      end

      def test_hears_a_result_of_every_status
        events = [SampleRun.sources_read, SampleRun.of_every_status]

        SampleProject.create { |root| assert_hears_without_changing(root, events) }
      end

      private def assert_hears_without_changing(root, events)
        reporter = reporter_under_test(SampleProject.config, root)
        events.each { |event| reporter.call(event) }

        assert_equal(SampleProject.files, SampleProject.read(root))
      end
    end
  end
end
