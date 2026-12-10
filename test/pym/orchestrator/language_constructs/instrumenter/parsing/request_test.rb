# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "json"
require "pym/orchestrator/language_constructs/instrumenter"
require "pym/orchestrator/language_constructs/instrumenter/parsing/request"
require "pym/parse_worker/request_reader"

module PokaYokeMutation
  class ParsingRequestTest < Minitest::Test
    parallelize_me!

    Request = Orchestrator::LanguageConstructs::Instrumenter::Parsing::Request
    RequestReader = ParseWorker::RequestReader
    PlainRedRabbit = Orchestrator::LanguageConstructs::Instrumenter::PlainRedRabbit
    Span = Orchestrator::LanguageConstructs::Instrumenter::Span
    private_constant(:PlainRedRabbit, :RequestReader, :Request, :Span)

    def plain(replacement: "a - b", id: 7)
      red_rabbit = SharedKernel::Verification::RedRabbit.new(
        id:, file: "lib/total.rb", construct_name: "ArithmeticOperator", start_offset: 8, end_offset: 13, replacement:
      )
      bodies = [Span.new(start_offset: 20, end_offset: 30)]
      PlainRedRabbit.new(red_rabbit:, bodies:, node: Span.new(start_offset: 8, end_offset: 13))
    end

    def test_a_line_carries_a_source_in_its_encoding
      source = "# encoding: Shift_JIS\nx = \"\x83\x41\"\n".dup.force_encoding(Encoding::Shift_JIS)
      read = RequestReader.read(Request.source(source))

      assert_equal([source, Encoding::Shift_JIS], [read, read.encoding])
    end

    def test_a_line_carries_a_source_that_is_not_valid_in_its_encoding
      source = "x = \"\xFF\"\n".dup.force_encoding(Encoding::UTF_8)

      assert_equal(source.b, RequestReader.read(Request.source(source)).b)
    end

    def test_a_line_carries_the_patches_of_each_plain_red_rabbit_in_order
      plains = [plain, plain(replacement: "a +", id: 8)]

      assert_equal(plains.map(&:patches), RequestReader.read(Request.plains(plains)))
    end

    def test_a_line_carries_a_replacement_in_any_bytes
      replacement = "\xE3\x81".b
      patches = RequestReader.read(Request.plains([plain(replacement:)])).first

      assert_equal(replacement, patches[1].text.b)
    end

    def test_every_line_is_one_line_of_json
      lines = [Request.source("a\nb\n"), Request.plains([plain(replacement: "a\nb")])]

      assert_equal([1, 1], lines.map { |line| JSON.parse(line) && line.lines.size })
    end
  end
end
