# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime/loader/evaluated"
require "tmpdir"

module PokaYokeMutation
  # Checks the record of the instrumented files whose whole text an evaluation
  # compiled, on files of its own in a temporary folder.
  class EvaluatedTest < Minitest::Test
    parallelize_me!

    DISCOUNT = "def self.rate(total) = (total >= 100) ? 10 : 0\n"
    WHERE = "spec/discount_spec.rb:3"
    private_constant(:DISCOUNT, :WHERE)

    def setup
      @folder = Dir.mktmpdir
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def file(name, text)
      File.join(@folder, name).tap { |path| File.binwrite(path, text) }
    end

    def test_an_evaluation_of_a_files_whole_text_records_the_file_and_where_it_ran
      discount = file("discount.rb", DISCOUNT)
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      evaluated.compiled(DISCOUNT.dup, WHERE)

      assert_equal({ discount => WHERE }, evaluated.files)
    end

    def test_an_evaluation_of_other_text_records_nothing
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([file("discount.rb", DISCOUNT)])
      evaluated.compiled("def self.rate(total) = 0\n", WHERE)

      assert_empty(evaluated.files)
    end

    # File.read on Windows reads a file in text mode, which turns each CRLF into
    # LF.
    def test_text_read_with_its_line_endings_turned_into_line_feeds_is_the_files_text
      discount = file("discount.rb", "module Discount\r\n  RATE = 10\r\nend\r\n")
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      evaluated.compiled("module Discount\n  RATE = 10\nend\n", WHERE)

      assert_equal([discount], evaluated.files.keys)
    end

    def test_text_read_with_its_carriage_returns_is_the_files_text
      discount = file("discount.rb", "module Discount\r\n  RATE = 10\r\nend\r\n")
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      evaluated.compiled("module Discount\r\n  RATE = 10\r\nend\r\n", WHERE)

      assert_equal([discount], evaluated.files.keys)
    end

    def test_of_two_files_of_one_size_only_the_one_whose_text_it_is_is_recorded
      first = file("first.rb", "FIRST = 1\n")
      second = file("second.rb", "OTHER = 2\n")
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([first, second])
      evaluated.compiled("OTHER = 2\n", WHERE)

      assert_equal([second], evaluated.files.keys)
    end

    def test_only_where_a_file_was_first_evaluated_is_kept
      discount = file("discount.rb", DISCOUNT)
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      evaluated.compiled(DISCOUNT, WHERE)
      evaluated.compiled(DISCOUNT, "spec/other_spec.rb:9")

      assert_equal({ discount => WHERE }, evaluated.files)
    end

    def test_a_file_that_cant_be_read_is_never_recorded
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([File.join(@folder, "gone.rb")])
      evaluated.compiled(DISCOUNT, WHERE)

      assert_empty(evaluated.files)
    end

    def test_a_file_gone_since_the_first_evaluation_is_never_recorded
      discount = file("discount.rb", DISCOUNT)
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      evaluated.compiled("RATE = 10\n", WHERE)
      File.delete(discount)
      evaluated.compiled(DISCOUNT, WHERE)

      assert_empty(evaluated.files)
    end

    # A process that evaluates no text reads no file.
    def test_the_files_are_read_at_the_first_evaluation_and_not_before
      discount = File.join(@folder, "discount.rb")
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      File.binwrite(discount, DISCOUNT)
      evaluated.compiled(DISCOUNT, WHERE)

      assert_equal([discount], evaluated.files.keys)
    end

    def test_the_files_are_a_copy_that_a_change_leaves_the_record_as_it_was
      discount = file("discount.rb", DISCOUNT)
      evaluated = ProjectProcess::Runtime::Loader::Evaluated.new([discount])
      evaluated.compiled(DISCOUNT, WHERE)
      evaluated.files.clear

      assert_equal([discount], evaluated.files.keys)
    end
  end
end
