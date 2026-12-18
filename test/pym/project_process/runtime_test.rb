# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks how the runtime makes the holder of the active red rabbit's ID. The tests
  # replace the constant in a module of their own, so this process keeps its
  # PokaYokeMutation::Active; test/pym/project_process/runtime/process_test.rb replaces the real one,
  # in processes of its own.
  #
  # This class runs serially because its tests read and write
  # PokaYokeMutation::ProjectProcess::Runtime::RECORDER, which every thread shares.
  class RuntimeTest < Minitest::Test
    # A collector that hands over the same messages at each drain. It is frozen,
    # because the holder that holds it is made shareable.
    Drained = Data.define(:messages) do
      def drain
        messages
      end
    end
    # A collector in a forked child that its parent started, which can't be
    # drained.
    Closed = Class.new do
      def drain
        raise(Ractor::ClosedError)
      end
    end
    private_constant(:Closed, :Drained)

    def namespace
      @namespace ||= Module.new
    end

    def process_collector
      @process_collector ||= ProjectProcess::Runtime::ProcessCollector.new
    end

    def recorder
      @recorder ||= ProjectProcess::Runtime::Recorder.new(process_collector)
    end

    def recording
      ProjectProcess::Runtime::Recording.new(collector: ProjectProcess::Runtime::Collector.new)
    end

    # The block of a message from another Ractor, where it must not run.
    def only_the_main_ractor
      raise(NotImplementedError, "a message from another Ractor reached the recorder")
    end

    def test_activate_sets_the_constant_to_a_shareable_holder
      # A holder that isn't frozen, as any object with the holder's methods can
      # be.
      holder = Struct.new(:id).new(7)
      ProjectProcess::Runtime.activate(holder, namespace)

      assert_equal(7, namespace::Active.id)
      assert(Ractor.shareable?(namespace::Active))
    end

    def test_activate_replaces_a_holder_already_there
      ProjectProcess::Runtime.activate(recording, namespace)
      ProjectProcess::Runtime.activate_red_rabbit(9, namespace)

      assert_equal(9, namespace::Active.id)
    end

    def test_a_red_rabbit_made_active_leaves_the_collector_its_parent_started
      process_collector.use(Closed.new)
      ProjectProcess::Runtime.activate_red_rabbit(9, namespace, process_collector)

      assert_nil(recorder.poka_yoke_started(:first))
    end

    # Under PokaYokeMutation, a top-level Active of the project's would be inherited
    # the same way, and the holder must not replace it.
    def test_activate_leaves_an_inherited_holder_alone
      parent = Class.new { const_set(:Active, :inherited) }
      namespace = Class.new(parent)
      ProjectProcess::Runtime.activate_red_rabbit(9, namespace)

      assert_equal([9, :inherited], [namespace::Active.id, parent::Active])
    end

    def test_activate_returns_the_holder
      holder = ProjectProcess::Runtime.activate_red_rabbit(9, namespace)

      assert_same(namespace::Active, holder)
    end

    def test_a_hit_with_a_red_rabbit_active_records_nothing
      holder = ProjectProcess::Runtime::ActiveRedRabbit.new(id: 7)

      assert_nil(holder.hit(910_001))
      refute_includes(ProjectProcess::Runtime::RECORDER.static, 910_001)
    end

    def test_a_hit_with_no_red_rabbit_active_goes_to_the_recorder
      holder = recording

      assert_nil(holder.hit(910_002, 910_003))
      assert_operator(Set[910_002, 910_003], :subset?, ProjectProcess::Runtime::RECORDER.static)
    end

    def test_no_red_rabbit_is_active_with_a_holder_that_records
      assert_nil(recording.id)
    end

    # Coverage counts no line that runs outside the main Ractor, so these tests
    # pass a stand-in for another Ractor. process_test.rb makes real hits in
    # other Ractors.
    def test_a_hit_from_another_ractor_goes_to_the_collector
      collector = []
      recording = ProjectProcess::Runtime::Recording.new(collector:)

      assert_nil(recording.deliver([910_004], Object.new) { only_the_main_ractor })
      assert_equal([[910_004]], collector)
      refute_includes(ProjectProcess::Runtime::RECORDER.static, 910_004)
    end

    def test_a_load_with_a_red_rabbit_active_records_nothing
      assert_nil(ProjectProcess::Runtime::ActiveRedRabbit.new(id: 7).load_began("lib/invoice.rb"))
    end

    def test_a_load_from_the_main_ractor_goes_to_the_recorder
      collector = []

      assert_nil(ProjectProcess::Runtime::Recording.new(collector:).load_began("lib/invoice.rb"))
      assert_empty(collector)
    end

    def test_a_load_from_another_ractor_goes_to_the_collector
      collector = []
      ProjectProcess::Runtime::Recording.new(collector:).deliver("lib/invoice.rb", Object.new) { only_the_main_ractor }

      assert_equal(["lib/invoice.rb"], collector)
    end

    def test_the_green_rabbit_test_hands_the_collector_to_the_recorder_and_the_holder
      collector = Drained.new([[7]])
      holder = ProjectProcess::Runtime::Recording.new(collector:)
      ProjectProcess::Runtime.start_green_rabbit_test(holder, namespace, process_collector)
      recorder.poka_yoke_started(:first)

      assert_equal([nil, collector, Set[7]], [namespace::Active.id, namespace::Active.collector, recorder.static])
    end

    def test_a_hit_from_the_main_ractor_skips_the_collector
      collector = []
      ProjectProcess::Runtime::Recording.new(collector:).hit(910_005)

      assert_empty(collector)
      assert_includes(ProjectProcess::Runtime::RECORDER.static, 910_005)
    end
  end
end
