# frozen_string_literal: true

require_relative("../../../../../support/running_syntax")
require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  class ParsingBatchTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    parallelize_me!

    class Worker
      attr_reader :log, :source

      def initialize(log = [], &verdict)
        @verdict = verdict
        @log = log
      end

      def give(source, _seconds)
        @source = source
      end

      def ask(plains)
        @log << [:ask, ids(plains)]
      end

      def verdicts(plains)
        @log << [:verdicts, ids(plains)]
        plains.map { |plain| @verdict.call(plain.red_rabbit.id) }
      end

      private def ids(plains)
        plains.map { |plain| plain.red_rabbit.id }
      end
    end

    SOURCE = "x = 1\n"
    private_constant(:SOURCE)

    def plains(count)
      Array.new(count) do |index|
        red_rabbit = SharedKernel::Verification::RedRabbit.new(
          id: index + 1, file: "lib/x.rb", construct_name: "Case", start_offset: 4, end_offset: 5, replacement: "y"
        )
        Instrumenter::PlainRedRabbit.new(
          red_rabbit:, bodies: [], node: Instrumenter::Span.new(start_offset: 4, end_offset: 5)
        )
      end
    end

    def odd_is_valid(log = [])
      Worker.new(log, &:odd?)
    end

    def run_batch(workers, sizes)
      all = plains(sizes.sum).each
      shares = sizes.map { |size| Array.new(size) { all.next } }
      Instrumenter::Parsing::Batch.new(SOURCE, shares, workers, RunningSyntax::SYNTAX).run
    end

    def test_it_gives_the_verdicts_in_the_order_of_the_plain_red_rabbits_whichever_worker_gave_them
      assert_equal([true, false, true, false, true], run_batch([odd_is_valid, odd_is_valid], [2, 3]))
    end

    def test_it_gives_each_worker_the_source
      workers = [odd_is_valid, odd_is_valid]
      run_batch(workers, [1, 1])

      assert_equal([SOURCE, SOURCE], workers.map(&:source))
    end

    def test_each_worker_is_asked_about_its_share_in_one_line_before_any_verdict_is_read
      log = []
      run_batch([odd_is_valid(log), odd_is_valid(log)], [2, 3])

      assert_equal([[:ask, [1, 2]], [:ask, [3, 4, 5]], [:verdicts, [1, 2]], [:verdicts, [3, 4, 5]]], log)
    end

    def test_a_worker_without_a_share_is_not_asked
      spare = odd_is_valid
      run_batch([odd_is_valid, spare], [1])

      assert_equal([nil, []], [spare.source, spare.log])
    end

    def test_it_gives_no_verdict_for_no_share
      assert_empty(run_batch([odd_is_valid], []))
    end

    def test_the_error_of_a_worker_passes_to_the_caller
      worker = Worker.new { |id| raise(Instrumenter::Error, "Stuck on mutant #{id}.") }
      error = assert_raises(Instrumenter::Error) { run_batch([worker], [1]) }

      assert_equal("Stuck on mutant 1.", error.message)
    end
  end
end
