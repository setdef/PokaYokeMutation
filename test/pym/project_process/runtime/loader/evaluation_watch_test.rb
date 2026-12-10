# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/loader_stand_in")

module PokaYokeMutation
  # Checks the watch of evaluations on a stand-in for its TracePoint, and on
  # files of its own in a temporary folder.
  #
  # This class runs serially because its tests replace
  # PokaYokeMutation::ProjectProcess::Runtime::Loader::EvaluationWatch::EVALUATED, a constant that
  # every thread reads.
  class EvaluationWatchTest < Minitest::Test
    include LoaderStandIn

    WATCH = ProjectProcess::Runtime::Loader::EvaluationWatch
    WHERE = "spec/discount_spec.rb:3"
    private_constant(:WATCH, :WHERE)

    # An instrumented file on disk, and its text, with the record started for
    # it.
    def recorded_discount
      discount.tap { |path,| WATCH.start([path]) }
    end

    def test_the_watch_starts_when_no_red_rabbit_is_active
      WATCH.watch(watch, ProjectProcess::Runtime::Recording.new(collector: nil))

      assert_equal(1, watch.starts)
    end

    # Only the loading check reads the watch's record, and a red rabbit test runs none.
    def test_the_watch_does_not_start_in_a_red_rabbit_test
      WATCH.watch(watch, ProjectProcess::Runtime::ActiveRedRabbit.new(id: 7))

      assert_equal(0, watch.starts)
    end

    def test_the_watch_stops_when_it_is_told_to
      WATCH.stop(watch)

      assert_equal(1, watch.stops)
    end

    def test_an_evaluation_of_a_files_whole_text_is_recorded_with_where_it_ran
      path, text = recorded_discount
      WATCH.heard(Trace.new(text, "spec/discount_spec.rb", 3))

      assert_equal({ path => WHERE }, WATCH.files)
    end

    # Ruby tells the watch of a load too, with no text, and the hook served it.
    def test_a_load_which_has_no_text_is_not_recorded
      path, = recorded_discount
      WATCH.heard(Trace.new(nil, path, 0))

      assert_empty(WATCH.files)
    end

    def test_a_new_start_begins_the_record_again
      path, text = recorded_discount
      WATCH.heard(Trace.new(text, "spec/discount_spec.rb", 3))
      WATCH.start([path])

      assert_empty(WATCH.files)
    end
  end
end
