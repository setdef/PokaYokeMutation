# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/slotted_work"

module PokaYokeMutation
  # What a forked child does with its slot: it puts it in its environment
  # before its work starts, so the project's tests read it, and every process
  # that they start inherits it. A Hash stands in for ENV.
  class SlottedWorkTest < Minitest::Test
    parallelize_me!

    # A forked child's work, which notes what the environment held when it ran,
    # and what it was given.
    class Work
      attr_reader :seen

      def initialize(environment)
        @environment = environment
      end

      def call(report)
        @seen = [@environment.dup, report]
        :done
      end
    end
    private_constant(:Work)

    def test_the_slot_is_in_the_environment_before_the_work_starts
      environment = { PYM_WORKER: "9", OTHER: "1" }.transform_keys(&:to_s)
      work = Work.new(environment)

      assert_equal(:done, ProjectProcess::SlottedWork.new(work, 2, environment).call(:report))
      assert_equal([{ PYM_WORKER: "2", OTHER: "1" }.transform_keys(&:to_s), :report], work.seen)
    end
  end
end
