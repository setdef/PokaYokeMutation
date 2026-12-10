# frozen_string_literal: true

require_relative("../../../../support/clear_text_output")

module PokaYokeMutation
  class ClearTextReportProjectTextTest < Minitest::Test
    parallelize_me!

    include ClearTextOutput

    PROBE = "\e]0;pwned\a\e[2J"
    SHOWN = '\e]0;pwned\a\e[2J'
    private_constant(:PROBE, :SHOWN)

    def named(name, id = "t1")
      SharedKernel::Verification::PokaYoke.new(id:, name:, file: Sample::TEST_FILE, location: nil)
    end

    def red_rabbit_at(start_offset, end_offset, replacement)
      SharedKernel::Verification::RedRabbit.new(
        id: 1, file: Sample::SOURCE_FILE, construct_name: "EqualityOperator", start_offset:, end_offset:, replacement:
      )
    end

    def test_shows_each_control_character_in_the_name_of_a_poka_yoke_in_the_tree_as_an_escape
      text = written { [green_rabbit_test_of([named("test_#{PROBE}\nnext")]), *completed(Run.falsely_accepted)] }

      assert_includes(text, "\n  ✘ test_#{SHOWN}\\nnext (control of 0)\n")
      refute_match(/[\e\a]/, text)
    end

    def test_shows_control_characters_in_the_name_of_a_poka_yoke_run_against_a_falsely_accepted_red_rabbit_as_an_escape
      poka_yoke = named("test_#{PROBE}")
      text = written do
        [green_rabbit_test_of([poka_yoke]), *completed(Run.falsely_accepted.with(controls: [poka_yoke.id]))]
      end

      assert_includes(text, "Controls:\n    test_#{SHOWN}\n")
      refute_match(/[\e\a]/, text)
    end

    def test_shows_each_control_character_in_the_source_of_a_red_rabbit_as_an_escape
      text = written do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "a = \"#{PROBE}\"\nb = 1\n")
        completed(Run.falsely_accepted.with(red_rabbit: red_rabbit_at(0, 1, "c")))
      end

      assert_includes(text, "-   a = \"#{SHOWN}\"\n+   c = \"#{SHOWN}\"\n")
      refute_match(/[\e\a]/, text)
    end

    def test_shows_each_control_character_in_the_replacement_of_a_red_rabbit_as_an_escape
      text = written do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "a = 1\n")
        completed(Run.falsely_accepted.with(red_rabbit: red_rabbit_at(4, 5, "\"#{PROBE}\"")))
      end

      assert_includes(text, "-   a = 1\n+   a = \"#{SHOWN}\"\n")
    end

    def test_shows_a_tab_in_the_source_of_a_red_rabbit_as_an_escape
      text = written do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "\tx = 1\n")
        completed(Run.falsely_accepted.with(red_rabbit: red_rabbit_at(5, 6, "2")))
      end

      assert_includes(text, "-   \\tx = 1\n+   \\tx = 2\n")
    end

    def test_writes_a_line_of_source_that_ends_with_a_carriage_return_and_a_line_feed_as_a_line
      text = written do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "a = 1\r\nb = 2\r\n")
        completed(Run.falsely_accepted.with(red_rabbit: red_rabbit_at(4, 12, "9")))
      end

      assert_includes(text, "-   a = 1\n-   b = 2\n+   a = 9\n")
      refute_includes(text, "\r")
    end

    def test_shows_a_carriage_return_inside_a_line_of_source_as_an_escape
      text = written do |root|
        File.binwrite(File.join(root, Sample::SOURCE_FILE), "a = 1 \rb\n")
        completed(Run.falsely_accepted.with(red_rabbit: red_rabbit_at(4, 5, "2")))
      end

      assert_includes(text, "-   a = 1 \\rb\n+   a = 2 \\rb\n")
    end
  end
end
