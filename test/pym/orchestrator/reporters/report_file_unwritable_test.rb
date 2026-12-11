# frozen_string_literal: true

require_relative("../../../support/refused_new_files")
require_relative("../../../support/report_file_building")
require "pym/orchestrator/reporters/report_file"

module PokaYokeMutation
  # Checks that ReportFile refuses a file that the system won't let it write, as soon as the green rabbit test ends,
  # so that no red rabbit runs for a log that can't be written.
  #
  # This class runs serially because its tests replace `File.open`, which every thread shares.
  class ReportFileUnwritableTest < Minitest::Test
    include ReportFileBuilding
    include RefusedNewFiles

    def test_refuses_a_folder_that_the_system_wont_let_it_write_in_as_the_green_rabbit_test_ends
      last_event, error = refused_at_the_last_event

      assert_instance_of(Orchestrator::Events::GreenRabbitTestCompleted, last_event)
      assert_match(%r{\AThe plain reporter couldn't write reports/plain\.txt: Permission denied}, error.message)
    end

    private def refused_at_the_last_event
      Sample.create do |root|
        reporter = reporter(root, file_name: "reports/plain.txt")
        last_event = nil
        error = refusing_new_files { assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { each_event(reporter) { |event| last_event = event } } }
        [last_event, error]
      end
    end

    private def each_event(reporter)
      Run.events.each do |event|
        yield(event)
        reporter.call(event)
      end
    end
  end
end
