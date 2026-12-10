# frozen_string_literal: true

require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/isolation/parent_raised"

module PokaYokeMutation
  # What the orchestrator makes of a line from the fork parent that holds an
  # error of the parent's own: a fault of this gem, with the parent's backtrace.
  class ParentRaisedTest < Minitest::Test
    parallelize_me!

    # The folder of a parent whose standard error ended with +errors+.
    Folder = Data.define(:tail)
    private_constant(:Folder)

    BACKTRACE = ["/project/test/helper.rb:3:in 'Kernel#require'", "/project/test/helper.rb:1:in '<main>'"].freeze
    private_constant(:BACKTRACE)

    def said(line)
      JSON.parse(JSON.generate(line))
    end

    def raised(line)
      assert_raises(SharedKernel::Protocol::RunMessages::Error) { Orchestrator::Isolation::ParentRaised.check(said(line), Folder.new("")) }
    end

    def test_an_error_that_the_parent_raised_has_the_backtrace_that_the_parent_wrote
      error = raised({ error: "Errno::EINTR: Interrupted system call", backtrace: BACKTRACE })

      assert_equal(BACKTRACE, error.backtrace)
      assert_equal("The fork parent raised Errno::EINTR: Interrupted system call.", error.message)
    end

    def test_an_error_that_the_parent_raised_with_no_backtrace_has_the_backtrace_of_where_it_was_raised
      error = raised({ error: "Errno::EINTR: Interrupted system call" })

      assert_includes(error.backtrace.first, "parent_raised.rb")
    end

    def test_a_backtrace_that_is_no_list_of_strings_is_left_out_of_an_error_that_the_parent_raised
      [[1, nil], ["a line", 1], "a string", { a: "b" }].each do |backtrace|
        error = raised({ error: "Errno::EINTR: Interrupted system call", backtrace: })

        assert_includes(error.backtrace.first, "parent_raised.rb")
      end
    end

    def test_a_line_about_a_run_is_returned_whatever_else_it_holds
      line = said({ red_rabbit: 7, error: "RuntimeError: boom", backtrace: BACKTRACE })

      assert_same(line, Orchestrator::Isolation::ParentRaised.check(line, Folder.new("")))
    end
  end
end
