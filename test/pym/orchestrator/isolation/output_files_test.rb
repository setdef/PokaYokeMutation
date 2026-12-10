# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/isolation/output_files"
require "tmpdir"

module PokaYokeMutation
  # The files of the fork parent's standard output and standard error, and the
  # end of its standard error that an error quotes.
  class OutputFilesTest < Minitest::Test
    parallelize_me!

    def tail(bytes, name = "7")
      Dir.mktmpdir do |folder|
        File.binwrite(File.join(folder, "#{name}.err"), bytes)
        Orchestrator::Isolation::OutputFiles.new(folder).tail(name)
      end
    end

    def test_the_end_of_standard_error_is_the_last_lines
      lines = (1..25).map { |number| "line #{number}\n" }

      assert_equal(lines.last(20).join, tail(lines.join))
    end

    def test_a_file_of_any_size_gives_the_end_of_its_last_bytes
      text = tail("#{'a' * 1_000_000}\nlast\n")

      assert_operator(text.bytesize, :<=, 8192)
      assert(text.end_with?("\nlast\n"))
    end

    def test_the_end_of_standard_error_is_valid_text_whatever_bytes_a_poka_yoke_wrote
      text = tail("before\n\xFF\xFE after\n".b)

      assert_equal([true, "before\n\uFFFD\uFFFD after\n"], [text.valid_encoding?, text])
    end

    def test_a_process_that_wrote_no_standard_error_has_an_empty_end
      Dir.mktmpdir { |folder| assert_equal("", Orchestrator::Isolation::OutputFiles.new(folder).tail("7")) }
    end
  end
end
