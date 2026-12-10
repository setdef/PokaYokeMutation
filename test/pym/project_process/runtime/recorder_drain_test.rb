# frozen_string_literal: true

require_relative("../../../support/runtime_stand_ins")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks how the hit recorder drains its collector: when it drains, which
  # bucket the messages land in, and that a refused start or finish drains
  # nothing.
  class RecorderDrainTest < Minitest::Test
    parallelize_me!

    include RuntimeStandIns

    def process_collector
      @process_collector ||= ProjectProcess::Runtime::ProcessCollector.new
    end

    def recorder
      @recorder ||= ProjectProcess::Runtime::Recorder.new(process_collector)
    end

    def during(poka_yoke)
      recorder.poka_yoke_started(poka_yoke)
      yield
      recorder.poka_yoke_finished(:passed)
    end

    def buckets
      [recorder.static, recorder.poka_yokes]
    end

    def everything
      [*buckets, recorder.loaded]
    end

    def test_it_drains_the_collector_when_asked
      process_collector.use(Queued.new([[7], "lib/between.rb"]))

      assert_equal([nil, Set[7], Set.new], [recorder.drain, recorder.static, recorder.loaded])
    end

    def test_asked_to_drain_with_no_collector_it_does_nothing
      assert_nil(recorder.drain)
    end

    def test_it_drains_the_collector_before_a_poka_yoke_starts_into_the_static_bucket
      process_collector.use(Queued.new([[7], "lib/between.rb"]))
      during(:first) { nil }

      assert_equal([Set[7], { first: Set.new }, Set.new], everything)
    end

    def test_it_drains_the_collector_after_a_poka_yoke_into_that_poka_yokes_bucket
      collector = Queued.new([])
      process_collector.use(collector)
      during(:first) { collector.messages.push([8], "lib/invoice.rb") }

      assert_equal([Set.new, { first: Set[8] }, Set["lib/invoice.rb"]], everything)
    end

    def test_a_poka_yoke_that_starts_while_another_is_running_drains_nothing
      collector = Queued.new([])
      recorder.poka_yoke_started(:first)
      process_collector.use(collector)
      collector.messages.push([7])
      assert_raises(RuntimeError) { recorder.poka_yoke_started(:second) }

      assert_equal([[7]], collector.messages)
    end

    def test_a_poka_yoke_that_finishes_with_none_running_drains_nothing
      collector = Queued.new([[7]])
      process_collector.use(collector)
      assert_raises(RuntimeError) { recorder.poka_yoke_finished(:passed) }

      assert_equal([[7]], collector.messages)
    end
  end
end
