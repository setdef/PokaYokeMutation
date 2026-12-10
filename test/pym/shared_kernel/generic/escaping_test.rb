# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/shared_kernel/generic/escaping"

module PokaYokeMutation
  # Checks how text from outside the process is written for a terminal: each
  # control character as an escape, so that a terminal has nothing to act on.
  class EscapingTest < Minitest::Test
    Escaping = SharedKernel::Generic::Escaping
    private_constant(:Escaping)

    parallelize_me!

    PROBE = "\e]0;pwned\a\e[2J"
    private_constant(:PROBE)

    def test_a_line_shows_each_control_character_as_an_escape
      assert_equal('\e]0;pwned\a\e[2J', Escaping.line(PROBE))
    end

    def test_a_line_shows_a_line_break_a_tab_a_carriage_return_and_a_nul_as_escapes
      assert_equal('a\nb\tc\rd\x00e', Escaping.line("a\nb\tc\rd\0e"))
    end

    def test_a_line_shows_delete_and_a_control_character_beyond_ascii_as_escapes
      assert_equal('\x7F\u0085\u009B', Escaping.line("\u007F\u0085\u009B"))
    end

    def test_a_line_leaves_printable_text_as_it_is
      text = "café ✓ 日本 a\\b \"quoted\" 'single'"

      assert_equal(text, Escaping.line(text))
    end

    def test_a_line_shows_each_byte_that_is_not_valid_utf8_as_the_replacement_character
      assert_equal("a\uFFFD\uFFFDb", Escaping.line("a\xFF\xFEb"))
    end

    def test_a_line_reads_bytes_as_utf8_whatever_their_tag
      assert_equal(["café ✓", Encoding::UTF_8], [Escaping.line("café ✓".b), Escaping.line("é".b).encoding])
    end

    def test_a_line_of_nothing_is_empty
      assert_equal(["", ""], [Escaping.line(nil), Escaping.line("")])
    end

    def test_a_line_leaves_its_argument_as_it_was
      text = "a\e"
      Escaping.line(text)

      assert_equal("a\e", text)
    end

    def test_lines_keep_the_line_breaks_and_show_every_other_control_character_as_an_escape
      assert_equal("first \\e[2J\nsecond\\ttab\n", Escaping.lines("first \e[2J\nsecond\ttab\n"))
    end

    def test_lines_keep_a_carriage_return_that_is_part_of_a_line_break
      assert_equal("one\r\ntwo\r\n", Escaping.lines("one\r\ntwo\r\n"))
    end

    def test_lines_show_a_carriage_return_that_is_no_part_of_a_line_break_as_an_escape
      assert_equal("x\\ry\\r\\r\r\nz", Escaping.lines("x\ry\r\r\r\nz"))
    end

    def test_lines_show_the_probe_as_an_escape
      assert_equal('\e]0;pwned\a\e[2J', Escaping.lines(PROBE))
    end

    def test_a_control_character_is_one_in_the_unicode_category_of_control_characters
      chars = ["\e", "\n", "\u0085", "a", "é", "\\"]

      assert_equal([true, true, true, false, false, false], chars.map { |char| Escaping.control?(char) })
    end
  end
end
