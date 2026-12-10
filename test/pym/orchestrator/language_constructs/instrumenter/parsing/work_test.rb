# frozen_string_literal: true

require_relative("../../../../../support/parse_workers")

module PokaYokeMutation
  class ParsingWorkTest < Minitest::Test
    parallelize_me!

    include ParseWorkers

    def shares(count, workers)
      Orchestrator::LanguageConstructs::Instrumenter::Parsing::Work.new("x = 1\n", plains(count)).shares(workers)
    end

    def ids(shares)
      shares.map { |share| share.map { |plain| plain.red_rabbit.id } }
    end

    def test_each_worker_gets_a_run_of_the_plain_red_rabbits_in_order_and_none_more_than_one_over_another
      assert_equal([[1, 2, 3], [4, 5], [6, 7]], ids(shares(7, 3)))
    end

    def test_a_worker_gets_no_share_when_there_are_fewer_plain_red_rabbits_than_workers
      assert_equal([[1], [2]], ids(shares(2, 3)))
    end

    def test_no_plain_red_rabbit_makes_no_share
      assert_empty(shares(0, 3))
    end
  end
end
