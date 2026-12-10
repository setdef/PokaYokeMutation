# frozen_string_literal: true

require_relative("../../../support/runtime_stand_ins")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks the collector that a process records with: which one it holds, when
  # its Ractor needs to start, what it drains, and the one green rabbit test per
  # process.
  class ProcessCollectorTest < Minitest::Test
    parallelize_me!

    include RuntimeStandIns

    def process_collector
      @process_collector ||= ProjectProcess::Runtime::ProcessCollector.new
    end

    def test_a_new_process_collector_holds_no_collector
      assert_equal([nil, []], [process_collector.unstarted, process_collector.drain])
    end

    def test_it_drains_the_collector_it_holds
      process_collector.use(Queued.new([[7], "lib/between.rb"]))

      assert_equal([[7], "lib/between.rb"], process_collector.drain)
    end

    def test_it_drains_nothing_once_it_holds_no_collector
      process_collector.use(Queued.new([[7]]))
      process_collector.use(nil)

      assert_empty(process_collector.drain)
    end

    def test_its_collector_is_unstarted_until_its_ractor_starts
      collector = ProjectProcess::Runtime::Collector.new
      process_collector.use(collector)
      before = process_collector.unstarted
      collector.started([], nil)

      assert_equal([collector, nil], [before, process_collector.unstarted])
    end

    def test_a_second_green_rabbit_test_in_one_process_raises
      process_collector.green_rabbit_test_started(nil)
      error = assert_raises(RuntimeError) { process_collector.green_rabbit_test_started(nil) }

      assert_includes(error.message, "twice in one process")
    end

    def test_a_green_rabbit_test_holds_the_collector_it_is_given
      collector = Queued.new([[7]])
      process_collector.green_rabbit_test_started(collector)

      assert_equal([[7]], process_collector.drain)
    end

    def test_a_forked_child_readies_a_green_rabbit_test_of_its_own
      process_collector.green_rabbit_test_started(nil, 1)

      assert_nil(process_collector.green_rabbit_test_started(nil, 2))
    end
  end
end
