# frozen_string_literal: true

require_relative("../../../../support/clear_text_output")

module PokaYokeMutation
  # Checks the log of a verification that ended at the plan: what it keeps of a
  # whole one's, the counts of its table, and the line of the minimum miss rate.
  class ClearTextReportEndedAtPlanTest < Minitest::Test
    parallelize_me!

    include ClearTextOutput

    def log
      <<~TEXT

        All poka-yokes/discount_test.rb
          ~ test_label [line 2] (control of 1)
          ✘ test_rate [line 3] (control of 0)

        [NoControls] EqualityOperator
        lib/shop/discount.rb:2:#{column_of('100')}
        -   #{LINE}
        +   #{LINE.sub('> 100', '> 101')}

        -------------|-------------|---------------|-----------|----------------|
                     | % Miss rate |               |           |                |
        File         |    at least | # no controls | # Pending | # CompileError |
        -------------|-------------|---------------|-----------|----------------|
        All files    |       50.00 |             1 |         1 |              0 |
         discount.rb |       50.00 |             1 |         1 |              0 |
        -------------|-------------|---------------|-----------|----------------|
        Miss rate at least 50.00%: 1 red rabbit has no controls, and 1 hasn't run through your poka-yokes.
      TEXT
    end

    def line_of(*statuses)
      text = written { [Orchestrator::Events::RunEndedAtPlan.new(results: results_of(statuses))] }
      text.lines.last
    end

    def results_of(statuses)
      statuses.map { |status| Run.no_controls.with(status:) }
    end

    def test_lists_each_red_rabbit_with_no_controls_and_counts_the_pending_ones
      assert_equal(log, written { Run.ended_at_plan })
    end

    def test_paints_no_miss_rate_in_the_color_of_a_zone
      text = written(color: true) { Run.ended_at_plan }

      refute_includes(text.lines.last(8).join, "\e[")
    end

    def test_counts_several_red_rabbits_in_the_plural
      assert_equal(
        "Miss rate at least 100.00%: 2 red rabbits have no controls, and 0 haven't run through your poka-yokes.\n",
        line_of("NoControls", "NoControls")
      )
    end

    def test_has_no_miss_rate_when_no_red_rabbit_is_pending_or_has_no_controls
      assert_equal(
        "Miss rate n/a: 0 red rabbits have no controls, and 0 haven't run through your poka-yokes.\n",
        line_of("Ignored", "CompileError")
      )
    end
  end
end
