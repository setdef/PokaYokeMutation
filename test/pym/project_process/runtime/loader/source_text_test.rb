# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime/loader/source_text"
require "tmpdir"

module PokaYokeMutation
  # Checks the text of Ruby source as File.read and File.binread both read it.
  class SourceTextTest < Minitest::Test
    def test_text_with_carriage_returns_is_the_same_text_with_line_feeds_alone
      assert_equal(
        ProjectProcess::Runtime::Loader::SourceText.of("RATE = 10\nEND = 1\n"),
        ProjectProcess::Runtime::Loader::SourceText.of("RATE = 10\r\nEND = 1\r\n")
      )
    end

    def test_text_in_another_encoding_with_the_same_bytes_is_the_same_text
      assert_equal(
        ProjectProcess::Runtime::Loader::SourceText.of("café = 1\n"),
        ProjectProcess::Runtime::Loader::SourceText.of("café = 1\n".b)
      )
    end

    def test_the_size_is_that_of_the_text_with_line_feeds_alone
      assert_equal(10, ProjectProcess::Runtime::Loader::SourceText.of("RATE = 10\r\n").size)
    end

    def test_a_file_is_read_as_its_bytes
      Dir.mktmpdir do |folder|
        path = File.join(folder, "rate.rb")
        File.binwrite(path, "RATE = 10\r\n")

        assert_equal(ProjectProcess::Runtime::Loader::SourceText.of("RATE = 10\n"), ProjectProcess::Runtime::Loader::SourceText.read(path))
      end
    end

    def test_a_file_has_its_own_size_and_that_of_its_text
      Dir.mktmpdir do |folder|
        path = File.join(folder, "rate.rb")
        File.binwrite(path, "RATE = 10\r\n")

        assert_equal([11, 10], ProjectProcess::Runtime::Loader::SourceText.sizes(path))
      end
    end

    def test_a_file_with_no_carriage_return_has_one_size
      Dir.mktmpdir do |folder|
        path = File.join(folder, "rate.rb")
        File.binwrite(path, "RATE = 10\n")

        assert_equal([10], ProjectProcess::Runtime::Loader::SourceText.sizes(path))
      end
    end

    def test_a_file_that_cant_be_read_has_no_size
      Dir.mktmpdir { |folder| assert_empty(ProjectProcess::Runtime::Loader::SourceText.sizes(File.join(folder, "gone.rb"))) }
    end

    def test_a_file_that_cant_be_read_has_no_text
      Dir.mktmpdir { |folder| assert_nil(ProjectProcess::Runtime::Loader::SourceText.read(File.join(folder, "gone.rb"))) }
    end
  end
end
