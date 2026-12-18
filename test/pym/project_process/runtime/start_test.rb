# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks how the runtime starts from the environment: with a red rabbit active,
  # or recording. The tests replace the constant in a module of their own, so this
  # process keeps its PokaYokeMutation::Active; process_test.rb replaces the real one, in
  # processes of its own.
  class StartTest < Minitest::Test
    parallelize_me!

    def namespace
      @namespace ||= Module.new
    end

    def process_collector
      @process_collector ||= ProjectProcess::Runtime::ProcessCollector.new
    end

    # ENV has only string keys, which RuboCop's Style/StringHashKeys forbids in a
    # literal.
    def environment(value)
      { PYM_ACTIVE_RED_RABBIT: value }.transform_keys(&:to_s)
    end

    def test_an_id_in_the_environment_makes_that_red_rabbit_active
      ProjectProcess::Runtime.start(environment("7"), namespace, process_collector)

      assert_equal(ProjectProcess::Runtime::ActiveRedRabbit.new(id: 7), namespace::Active)
    end

    # The collector's Ractor starts at the project's first Ractor.new, not
    # here: the test process has none.
    def test_no_id_in_the_environment_starts_recording_with_a_collector_not_yet_started
      ProjectProcess::Runtime.start({}, namespace, process_collector)
      collector = namespace::Active.collector

      assert_equal(
        [nil, ProjectProcess::Runtime::Collector, false],
        [namespace::Active.id, collector.class, collector.started?]
      )
    end

    def test_a_second_green_rabbit_test_in_one_process_raises
      holder = ProjectProcess::Runtime::Recording.new(collector: ProjectProcess::Runtime::Collector.new)
      ProjectProcess::Runtime.start_green_rabbit_test(holder, namespace, process_collector)
      error = assert_raises(RuntimeError) { ProjectProcess::Runtime.start_green_rabbit_test(holder, namespace, process_collector) }

      assert_includes(error.message, "twice in one process")
    end

    def test_an_id_that_is_not_a_decimal_integer_raises
      ["", "seven", "0x7"].each do |value|
        assert_raises(ArgumentError) { ProjectProcess::Runtime.start(environment(value), namespace, process_collector) }
      end
    end
  end
end
