# frozen_string_literal: true

require_relative("../../../../support/clear_text_output")
require_relative("../../../../support/testing/reporter_contract")

module PokaYokeMutation
  # The expected text is what StrykerJS's clear-text reporter writes for the same run.
  class ClearTextReportTest < Minitest::Test
    parallelize_me!

    include Testing::ReporterContract
    include ClearTextOutput

    TABLE = <<~TABLE
      -------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                   |        % Miss rate |            |           |                    |               |                |                |
      File         | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
      -------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
      All files    | 66.67 |      50.00 |          1 |         0 |                  1 |             1 |              0 |              0 |
       discount.rb | 66.67 |      50.00 |          1 |         0 |                  1 |             1 |              0 |              0 |
      -------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
      Miss rate 66.67%, in the red zone.
    TABLE
    private_constant(:TABLE)

    def reporter_under_test(config, root)
      Orchestrator::Reporters::ClearText::Report.new(config:, root:, io: StringIO.new, color: false)
    end

    def falsely_accepted_text
      <<~TEXT

        All poka-yokes/discount_test.rb
          ~ test_label [line 2] (control of 1)
          ✓ test_rate [line 3] (rejected 1)

        [FalselyAccepted] EqualityOperator
        lib/shop/discount.rb:2:#{column_of('> 100')}
        -   #{LINE}
        +   #{LINE.sub('> 100', '>= 100')}
        Controls:
            test_label

      TEXT
    end

    def no_controls_text
      <<~TEXT

        [NoControls] EqualityOperator
        lib/shop/discount.rb:2:#{column_of('100')}
        -   #{LINE}
        +   #{LINE.sub('> 100', '> 101')}

        Ran 0.67 poka-yokes per red rabbit on average.
      TEXT
    end

    def test_writes_the_red_rabbits_that_the_poka_yokes_missed_then_the_table_and_the_zone
      assert_equal(falsely_accepted_text + no_controls_text + TABLE, written { Run.events })
    end

    def test_writes_nothing_before_the_run_completes
      assert_equal("", written { Run.events[..-2] })
    end

    def test_says_in_place_of_the_average_that_0_red_rabbits_ran_for_a_run_with_no_red_rabbits
      text = written { Run.without_red_rabbits }

      assert_equal(
        "\nAll poka-yokes/discount_test.rb\n  ✘ test_label [line 2] (control of 0)\n  " \
          "✘ test_rate [line 3] (control of 0)\n\nRan 0 red rabbits through your poka-yokes.\n-",
        text[/\A.*?\n-/m]
      )
    end

    def test_paints_the_location_and_the_quoted_lines_when_color_is_on
      text = written(color: true) { completed(Run.falsely_accepted) }

      assert_includes(
        text,
        "\e[36mlib/shop/discount.rb\e[39m:\e[33m2\e[39m:\e[33m#{column_of('> 100')}\e[39m\n" \
          "\e[31m-   #{LINE}\e[39m\n\e[32m+   #{LINE.sub('> 100', '>= 100')}\e[39m\n"
      )
    end

    def test_colors_a_miss_rate_by_the_zones_of_the_config
      text = written(color: true, config: Sample.config(zone_yellow: 60, zone_red: 80)) { Run.events }

      assert_includes(text, "|\e[33m 66.67 \e[39m|\e[32m      50.00 \e[39m|")
    end

    def test_paints_the_line_of_the_miss_rate_in_the_color_of_its_zone
      text = written(color: true, config: Sample.config(zone_yellow: 60, zone_red: 80)) { Run.events }

      assert_equal("\e[33mMiss rate 66.67%, in the yellow zone.\e[39m\n", text.lines.last)
    end

    def test_says_that_no_red_rabbit_counts_toward_the_miss_rate_of_a_run_without_one
      text = written { Run.without_red_rabbits }

      assert_equal("Miss rate n/a: 0 red rabbits detected or missed.\n", text.lines.last)
    end

    def test_paints_nothing_when_color_is_off
      refute_includes(written { Run.events }, "\e[")
    end
  end
end
