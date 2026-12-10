# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/incremental/fit"

module PokaYokeMutation
  # Checks that a stored result fits a red rabbit test only when the red rabbit
  # test could have given it: the same red rabbit, kind of red rabbit test, and
  # controls, a status that `pym` stores, one rejecting poka-yoke among the red
  # rabbit test's for a rejected red rabbit and none otherwise, and no more
  # completed poka-yokes than the red rabbit test runs.
  class FitTest < Minitest::Test
    parallelize_me!

    include SampleValues

    def fits?(**changes)
      Orchestrator::Incremental::Fit.new(red_rabbit_test, red_rabbit_result.with(**changes)).fits?
    end

    def test_a_result_that_the_run_gave_fits
      assert_predicate(Orchestrator::Incremental::Fit.new(red_rabbit_test, red_rabbit_result), :fits?)
    end

    def test_each_other_status_that_a_run_stores_fits_with_no_rejecting_poka_yoke
      assert_equal([true] * 2, %w[FalselyAccepted Timeout].map { |status| fits?(status:, rejected_by: []) })
    end

    def test_each_status_that_no_run_stores_does_not_fit
      statuses = %w[NoControls Ignored CompileError RuntimeError]

      assert_equal([false] * 4, statuses.map { |status| fits?(status:, rejected_by: []) })
    end

    def test_another_red_rabbit_or_kind_of_run_or_other_controls_does_not_fit
      changes = [{ red_rabbit: red_rabbit.with(replacement: "+") }, { static: true }, { controls: [] }]

      assert_equal([false] * 3, changes.map { |change| fits?(**change) })
    end

    def test_a_rejecting_poka_yoke_that_the_run_does_not_run_does_not_fit
      refute(fits?(rejected_by: ["Shop::OtherTest#test_total"]))
    end

    def test_a_rejected_red_rabbit_with_no_rejecting_poka_yoke_and_a_red_rabbit_falsely_accepted_with_one_do_not_fit
      assert_equal([false, false], [fits?(rejected_by: []), fits?(status: "FalselyAccepted")])
    end

    def test_more_completed_poka_yokes_than_the_run_runs_or_fewer_than_none_do_not_fit
      counts = [2, -1, 0].map { |poka_yokes_completed| fits?(poka_yokes_completed:) }

      assert_equal([false, false, true], counts)
    end
  end
end
