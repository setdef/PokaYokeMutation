# frozen_string_literal: true

require_relative("../../../../support/clear_text_output")

module PokaYokeMutation
  # The expected tree is what StrykerJS's clear-text reporter writes with `reportTests`.
  class ClearTextReportTestsTest < Minitest::Test
    parallelize_me!

    include ClearTextOutput

    def build_test(file, name, line: 2)
      location = line && SharedKernel::Verification::Location.new(
        start: SharedKernel::Verification::Position.new(line:, column: 3),
        end: SharedKernel::Verification::Position.new(line:, column: 30)
      )
      SharedKernel::Verification::PokaYoke.new(id: "#{file}##{name}", name:, file:, location:)
    end

    def tree_of(poka_yokes, *results, color: false)
      text = written(color:) { [green_rabbit_test_of(poka_yokes), *completed(*results)] }
      text[/\A\n(.*?)\n\n/m, 1]
    end

    def rejected_by(poka_yoke, id: 2)
      Run.rejected(id:).with(rejected_by: [poka_yoke.id], controls: [poka_yoke.id])
    end

    def test_writes_the_tree_of_poka_yokes_before_the_red_rabbits_of_the_sample_run
      assert_equal(
        "All poka-yokes/discount_test.rb\n  ~ test_label [line 2] (control of 1)\n  ✓ test_rate [line 3] (rejected 1)",
        tree_of(Sample.poka_yokes, *Run.events.last.results)
      )
    end

    def test_says_that_a_poka_yoke_rejected_one_red_rabbit_for_each_red_rabbit_it_rejected
      poka_yoke = build_test("test/a_test.rb", "test_a")
      results = [rejected_by(poka_yoke), rejected_by(poka_yoke, id: 4)]

      assert_equal("All poka-yokes/a_test.rb\n  ✓ test_a [line 2] (rejected 2)", tree_of([poka_yoke], *results))
    end

    def test_says_that_a_poka_yoke_that_rejected_a_red_rabbit_rejected_it_though_it_had_more_red_rabbits_as_controls
      poka_yoke = build_test("test/a_test.rb", "test_a")
      results = [rejected_by(poka_yoke), Run.falsely_accepted.with(controls: [poka_yoke.id])]

      assert_equal("All poka-yokes/a_test.rb\n  ✓ test_a [line 2] (rejected 1)", tree_of([poka_yoke], *results))
    end

    def test_counts_a_red_rabbit_once_for_each_time_the_report_names_the_poka_yoke_in_controls
      poka_yoke = build_test("test/a_test.rb", "test_a")
      twice = Run.falsely_accepted.with(controls: [poka_yoke.id, poka_yoke.id])

      assert_equal("All poka-yokes/a_test.rb\n  ~ test_a [line 2] (control of 2)", tree_of([poka_yoke], twice))
    end

    def test_marks_a_poka_yoke_that_reached_no_red_rabbit
      poka_yoke = build_test("test/a_test.rb", "test_a")

      assert_equal(
        "All poka-yokes/a_test.rb\n  ✘ test_a [line 2] (control of 0)",
        tree_of([poka_yoke], Run.falsely_accepted)
      )
    end

    def test_leaves_out_the_line_of_a_poka_yoke_that_has_no_location
      poka_yoke = build_test("test/a_test.rb", "test_a", line: nil)

      assert_equal("All poka-yokes/a_test.rb\n  ✘ test_a (control of 0)", tree_of([poka_yoke], Run.falsely_accepted))
    end

    def test_lists_the_poka_yokes_of_a_file_in_the_order_of_the_green_rabbit_test
      poka_yokes = [build_test("test/a_test.rb", "test_b", line: 5), build_test("test/a_test.rb", "test_a", line: 3)]

      assert_equal(
        "All poka-yokes/a_test.rb\n  ✘ test_b [line 5] (control of 0)\n  ✘ test_a [line 3] (control of 0)",
        tree_of(poka_yokes, Run.falsely_accepted)
      )
    end

    def test_writes_no_tree_for_a_run_whose_green_rabbit_test_listed_no_poka_yoke
      text = written { completed(Run.falsely_accepted) }

      assert_equal("\n\n[FalselyAccepted] EqualityOperator", text.lines.first(3).join.chomp)
    end

    def test_paints_the_mark_and_the_name_of_each_poka_yoke_when_color_is_on
      tree = tree_of(Sample.poka_yokes, *Run.events.last.results, color: true)

      assert_equal(
        [
          "All poka-yokes/discount_test.rb",
          "  \e[94m~\e[39m \e[90mtest_label [line 2]\e[39m (control of 1)",
          "  \e[92m✓\e[39m \e[90mtest_rate [line 3]\e[39m (rejected 1)",
        ],
        tree.lines.map(&:chomp)
      )
    end

    def test_paints_the_mark_of_a_poka_yoke_that_reached_no_red_rabbit_red
      poka_yoke = build_test("test/a_test.rb", "test_a")

      assert_includes(
        tree_of([poka_yoke], Run.falsely_accepted, color: true),
        "\e[91m✘\e[39m \e[90mtest_a [line 2]\e[39m (control of 0)"
      )
    end
  end
end
