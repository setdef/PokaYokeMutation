# frozen_string_literal: true

require_relative("../../../../support/clear_text_output")

module PokaYokeMutation
  class ClearTextReportRedRabbitsTest < Minitest::Test
    PokaYoke = SharedKernel::Verification::PokaYoke
    private_constant(:PokaYoke)

    parallelize_me!

    include ClearTextOutput

    def tests_named(count)
      (1..count).map do |number|
        PokaYoke.new(id: "t#{number}", name: "test_#{number}", file: Sample::TEST_FILE, location: nil)
      end
    end

    def written_for_tests(count)
      poka_yokes = tests_named(count)
      written do
        [green_rabbit_test_of(poka_yokes), *completed(Run.falsely_accepted.with(controls: poka_yokes.map(&:id)))]
      end
    end

    def test_says_that_a_static_red_rabbit_falsely_accepted_ran_every_poka_yoke
      text = written { completed(Run.falsely_accepted.with(static: true)) }

      assert_includes(text, "+   #{LINE.sub('> 100', '>= 100')}\nRan this red rabbit through every poka-yoke.\n\n")
    end

    def test_lists_no_poka_yoke_for_a_red_rabbit_falsely_accepted_whose_poka_yokes_the_green_rabbit_test_did_not_list
      refute_includes(written { completed(Run.falsely_accepted) }, "Controls:")
    end

    def test_describes_only_the_red_rabbits_that_were_falsely_accepted_or_had_no_controls
      text = written { [Run.of_every_status] }

      assert_equal(
        ["[FalselyAccepted] EqualityOperator", "[NoControls] EqualityOperator"],
        text.lines.map(&:chomp).grep(/\A\[/)
      )
    end

    def test_names_a_poka_yoke_once_however_often_it_reached_the_red_rabbit_falsely_accepted
      twice = [Sample::LABEL_TEST, Sample::LABEL_TEST, Sample::RATE_TEST]
      text = written { [Sample.green_rabbit_test_completed, *completed(Run.falsely_accepted.with(controls: twice))] }

      assert_includes(text, "Controls:\n    test_label\n    test_rate\n\n\n")
    end

    def test_says_nothing_about_the_poka_yokes_of_a_red_rabbit_that_no_poka_yoke_reached
      text = written { completed(Run.no_controls.with(controls: [Sample::LABEL_TEST], static: true)) }

      refute_match(/^Controls:|^Ran this red rabbit/, text)
    end

    def test_lists_the_first_three_poka_yokes_that_ran_and_counts_the_rest
      listed = "Controls:\n    test_1\n    test_2\n    test_3\n  and 2 more poka-yokes\n\n\n"

      assert_includes(written_for_tests(5), listed)
    end

    def test_says_poka_yoke_in_the_singular_for_one_more
      assert_includes(written_for_tests(4), "    test_3\n  and 1 more poka-yoke\n")
    end

    def test_lists_every_poka_yoke_when_there_are_three_or_fewer
      assert_includes(written_for_tests(3), "    test_3\n\n\n")
    end

    def red_rabbit_at(start_offset, end_offset, replacement)
      SharedKernel::Verification::RedRabbit.new(
        id: 1, file: Sample::SOURCE_FILE, construct_name: "EqualityOperator", start_offset:, end_offset:, replacement:
      )
    end

    def test_leaves_out_the_blank_lines_of_a_red_rabbit_that_spans_them
      text = written do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "a = 1\n\nb = 2\n")
        completed(Run.falsely_accepted.with(red_rabbit: red_rabbit_at(4, 12, "9")))
      end

      assert_includes(text, "-   a = 1\n-   b = 2\n+   a = 9\n")
    end

    def test_quotes_each_line_of_a_red_rabbit_that_spans_lines
      text = written { completed(Run.result("100\n  def rate", "99 +\n  def rate")) }
      second = Sample::SOURCE.lines[2].chomp

      assert_includes(text, "-   #{LINE}\n-   #{second}\n+   #{LINE.sub('100', '99 +')}\n+   #{second}\n")
    end
  end
end
