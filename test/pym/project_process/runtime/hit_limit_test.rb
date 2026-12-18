# frozen_string_literal: true

require_relative("../../../support/project_side_stand_ins")
require "pym/project_process/reuse"
require "pym/project_process/runtime"
require "pym/project_process/runtime/green_rabbit_test_poka_yokes"

module PokaYokeMutation
  # Checks how a project process learns and heeds the hit limits: the green rabbit test counts
  # only when the workers beside it may run more than one red rabbit test, and the code of a red
  # rabbit with a hit limit counts its runs. The holders replace the constant in a module of
  # their own, so this process keeps its PokaYokeMutation::Active.
  #
  # This class runs serially because its tests read and write
  # PokaYokeMutation::ProjectProcess::Runtime::RECORDER, HIT_COUNTS, and HIT_COUNT, which every
  # thread shares.
  class HitLimitTest < Minitest::Test
    # A collector with nothing to drain. It is frozen, because the holder that holds it is made
    # shareable.
    Drained = Data.define do
      def drain
        []
      end
    end
    private_constant(:Drained)

    def namespace
      @namespace ||= Module.new
    end

    def test_the_green_rabbit_test_counts_for_hit_limits_unless_each_worker_runs_one_red_rabbit_test
      runner = ProjectSideStandIns::Runner.new
      holders = %w[1 0 2].map { |limit| ProjectProcess::Reuse.parse(limit).works(runner, "folder").holder }

      assert_equal([ProjectProcess::Runtime::Recording, *[ProjectProcess::Runtime::Counting] * 2], holders)
    end

    def test_a_counting_holder_counts_each_hit_and_records_it
      before = ProjectProcess::Runtime::HIT_COUNTS.to_h.fetch(910_006, 0)
      2.times { ProjectProcess::Runtime::Counting.new(collector: []).hit(910_006) }

      assert_equal(before + 2, ProjectProcess::Runtime::HIT_COUNTS.to_h[910_006])
      assert_includes(ProjectProcess::Runtime::RECORDER.static, 910_006)
    end

    # A loader that found every file loaded through its hook.
    Hooked = Data.define do
      def check
        []
      end

      def loaded
        []
      end
    end
    private_constant(:Hooked)

    def test_the_green_rabbit_test_gives_the_hits_that_it_counted
      ProjectProcess::Runtime::Counting.new(collector: []).hit(910_007)
      poka_yokes = ProjectProcess::Runtime::GreenRabbitTestPokaYokes.new(
        ProjectSideStandIns::Runner.new, [], ProjectProcess::Runtime::Recorder.new, Hooked.new
      )

      assert_equal(ProjectProcess::Runtime::HIT_COUNTS.to_h, poka_yokes.call(Minitest::Mock.new).hit_counts)
    end

    def test_hit_counts_count_each_red_rabbits_hits
      counts = ProjectProcess::Runtime::HitCounts.new
      2.times { counts.count([1, 2]) }
      counts.count([2])

      assert_equal({ 1 => 2, 2 => 3 }, counts.to_h)
    end

    def test_a_green_rabbit_test_that_counts_gets_a_counting_holder
      holder = ProjectProcess::Runtime::Counting.new(collector: Drained.new)
      ProjectProcess::Runtime.start_green_rabbit_test(holder, namespace, ProjectProcess::Runtime::ProcessCollector.new)

      assert_instance_of(ProjectProcess::Runtime::Counting, namespace::Active)
    end

    def test_a_green_rabbit_test_that_records_with_another_holder_keeps_its_collector
      collector = Drained.new
      ProjectProcess::Runtime.activate(ProjectProcess::Runtime::Recording.new(collector:), namespace)
      ProjectProcess::Runtime.record_with(ProjectProcess::Runtime::Counting, namespace)

      assert_equal(ProjectProcess::Runtime::Counting.new(collector:), namespace::Active)
    end

    def test_a_green_rabbit_test_that_records_with_the_holder_it_has_keeps_it
      holder = ProjectProcess::Runtime::Recording.new(collector: Drained.new)
      ProjectProcess::Runtime.activate(holder, namespace)
      ProjectProcess::Runtime.record_with(ProjectProcess::Runtime::Recording, namespace)

      assert_same(holder, namespace::Active)
    end

    def test_a_hit_limit_goes_to_the_active_red_rabbit_and_starts_the_count_again
      ProjectProcess::Runtime.activate_red_rabbit(9, namespace)
      ProjectProcess::Runtime.limit_hits(5, namespace)
      namespace::Active.ran
      ProjectProcess::Runtime.limit_hits(300, namespace)

      active = namespace::Active

      assert_equal([9, 300, 0], [active.id, active.hit_limit, ProjectProcess::Runtime::HIT_COUNT.count])
    end

    def test_the_runs_past_a_hit_limit_are_known_and_the_runs_within_it_are_not
      ProjectProcess::Runtime.activate_red_rabbit(9, namespace)
      holder = ProjectProcess::Runtime.limit_hits(5, namespace)
      5.times { holder.ran }
      within = ProjectProcess::Runtime.hits_past(5)

      assert_equal([nil, 5], [within, ProjectProcess::Runtime.hits_past(4)])
    end

    def test_the_code_of_a_red_rabbit_with_a_hit_limit_counts_its_runs_and_raises_past_the_limit
      ProjectProcess::Runtime.activate_red_rabbit(9, namespace)
      holder = ProjectProcess::Runtime.limit_hits(2, namespace)
      2.times { holder.ran }

      assert_raises(ProjectProcess::Runtime::HitCount::Reached) { holder.ran }
      assert_equal(3, ProjectProcess::Runtime::HIT_COUNT.count)
    end

    def test_the_code_of_a_red_rabbit_without_a_hit_limit_leaves_the_count_alone
      before = ProjectProcess::Runtime::HIT_COUNT.count
      holder = ProjectProcess::Runtime.activate_red_rabbit(9, namespace)
      3.times { holder.ran }

      assert_equal(before, ProjectProcess::Runtime::HIT_COUNT.count)
    end
  end
end
