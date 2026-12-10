# frozen_string_literal: true

require_relative("../test_helper")
require "minitest/mock"
require "pym/orchestrator/language_constructs/instrumenter/parsing/request"
require "pym/orchestrator/language_constructs/instrumenter/plain_red_rabbit"
require "pym/orchestrator/language_constructs/instrumenter/span"
require "pym/parse_worker"
require "pym/shared_kernel/verification/red_rabbit"
require "stringio"

module PokaYokeMutation
  # This class runs serially because its tests replace `Syntax.read`, which every thread shares.
  class ParseWorkerTest < Minitest::Test
    Request = Orchestrator::LanguageConstructs::Instrumenter::Parsing::Request
    Syntax = SharedKernel::LanguageConstructs::Syntax
    private_constant(:Request, :Syntax)

    def plain(id, replacement, range)
      red_rabbit = SharedKernel::Verification::RedRabbit.new(
        id:, file: "a.rb", construct_name: "Case", start_offset: range.begin, end_offset: range.end, replacement:
      )
      node = Orchestrator::LanguageConstructs::Instrumenter::Span.new(start_offset: range.begin, end_offset: range.end)
      Orchestrator::LanguageConstructs::Instrumenter::PlainRedRabbit.new(red_rabbit:, bodies: [], node:)
    end

    def answers(*lines, syntax: RUBY_VERSION)
      output = StringIO.new
      texts = lines.map { |line| "#{line}\n" }
      input = StringIO.new(texts.join)
      ParseWorker.serve(syntax, input, output)
      written = output.string.lines
      written.map(&:chomp)
    end

    def test_a_source_gets_no_answer
      assert_empty(answers(Request.source("p 1\n")))
    end

    def test_a_plain_red_rabbit_that_parses_is_answered_valid
      lines = answers(Request.source("total = a + b\n"), Request.plains([plain(1, "a - b", 8...13)]))

      assert_equal(["1"], lines)
    end

    def test_a_plain_red_rabbit_that_does_not_parse_is_answered_invalid
      lines = answers(Request.source("total = a + b\n"), Request.plains([plain(2, "a +", 8...13)]))

      assert_equal(["0"], lines)
    end

    # An assignment to an index with a keyword argument parses as Ruby 3.3 and
    # not as Ruby 3.4 or later.
    def test_it_parses_with_the_syntax_of_the_ruby_it_is_given
      edit = Request.plains([plain(1, "a[k: 1] = 2", 0...5)])
      lines = %w[3.3.7 3.4.1].map { |syntax| answers(Request.source("x = 2\n"), edit, syntax:) }

      assert_equal([["1"], ["0"]], lines)
    end

    def test_it_parses_partial_scripts_when_its_syntax_says_so
      edit = Request.plains([plain(1, "yield", 0...3)])
      lines = %w[whole partial].map { |script| answers(Request.source("nil;\n"), edit, syntax: [RUBY_VERSION, script]) }

      assert_equal([["0"], ["1"]], lines)
    end

    def test_the_plain_red_rabbits_of_one_line_get_one_line_with_their_verdicts_in_order
      group = [plain(1, "a +", 8...13), plain(2, "a - b", 8...13), plain(3, "a *", 8...13)]
      lines = answers(Request.source("total = a + b\n"), Request.plains(group))

      assert_equal(["010"], lines)
    end

    def written_before_each_parse(*lines)
      texts = lines.map { |line| "#{line}\n" }
      input = StringIO.new(texts.join)
      output = StringIO.new
      written = []
      syntax = Syntax.new(ruby_version: RUBY_VERSION)
      recording = Object.new
      recording.define_singleton_method(:parse) { |text| (written << output.string.dup) && syntax.parse(text) }
      Syntax.stub(:read, recording) { ParseWorker.serve(RUBY_VERSION, input, output) }
      [*written, output.string]
    end

    def test_it_writes_each_verdict_before_it_parses_the_next_plain_red_rabbit
      group = [plain(1, "a +", 8...13), plain(2, "a - b", 8...13), plain(3, "a *", 8...13)]
      written = written_before_each_parse(Request.source("total = a + b\n"), Request.plains(group))

      assert_equal(["", "0", "01", "010\n"], written)
    end

    def test_a_source_replaces_the_one_before_it
      # The same edit leaves "x = (y) +", which doesn't parse, in the first
      # file, and "x = (y)", which does, in the second.
      edit = Request.plains([plain(1, "y", 4...5)])
      lines = answers(Request.source("x = 1 +\n"), edit, Request.source("x = 1\n"), edit)

      assert_equal(%w[0 1], lines)
    end

    def test_no_lines_get_no_answers
      assert_empty(answers)
    end
  end
end
