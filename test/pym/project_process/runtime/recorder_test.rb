# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks the buckets that the hit recorder keeps and the files it lists.
  # recorder_drain_test.rb checks how it drains its collector, and
  # static_hits_test.rb checks hits made while a file loads inside a test.
  class RecorderTest < Minitest::Test
    parallelize_me!

    def recorder
      @recorder ||= ProjectProcess::Runtime::Recorder.new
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

    def test_a_new_recorder_has_no_hits
      assert_equal([Set.new, {}, Set.new], everything)
    end

    def test_hits_before_any_poka_yoke_land_in_the_static_bucket
      recorder.record([7, 8])
      recorder.record([9])

      assert_equal([Set[7, 8, 9], {}], buckets)
    end

    def test_hits_during_a_poka_yoke_land_in_that_poka_yokes_bucket
      during(:first) { recorder.record([7]) }
      during(:second) { recorder.record([8]) }

      assert_equal([Set.new, { first: Set[7], second: Set[8] }], buckets)
    end

    def test_hits_between_poka_yokes_land_in_the_static_bucket
      during(:first) { nil }
      recorder.record([7])

      assert_equal([Set[7], { first: Set.new }], buckets)
    end

    def test_the_buckets_it_returns_are_copies
      recorder.record([7])
      during(:first) do
        recorder.record([8])
        recorder.load_began("lib/invoice.rb")
      end
      static, poka_yokes, loaded = everything
      [static, poka_yokes[:first], loaded].each(&:clear)

      assert_equal([Set[7], { first: Set[8] }, Set["lib/invoice.rb"]], everything)
    end

    def test_it_lists_every_file_whose_load_began_during_a_poka_yoke
      recorder.load_began("lib/before.rb")
      during(:first) { recorder.load_began("lib/invoice.rb") }
      recorder.load_began("lib/between.rb")
      during(:second) { recorder.load_began("lib/tax.rb") }

      assert_equal(Set["lib/invoice.rb", "lib/tax.rb"], recorder.loaded)
    end

    # A runner adapter that reports out of order has a fault, and the recorder
    # can't tell which bucket a hit belongs to, so it raises and keeps its state.
    def test_a_poka_yoke_that_starts_while_another_is_running_raises_naming_both
      recorder.poka_yoke_started(:first)
      error = assert_raises(RuntimeError) { recorder.poka_yoke_started(:second) }

      assert_equal(
        "The test runner adapter reported that :second started while :first was still running, " \
          "so pym can't tell which poka-yokes are each red rabbit's controls.",
        error.message
      )
    end

    def test_a_poka_yoke_that_starts_while_another_is_running_changes_nothing
      recorder.poka_yoke_started(:first)
      assert_raises(RuntimeError) { recorder.poka_yoke_started(:second) }
      recorder.record([7])
      recorder.poka_yoke_finished(:passed)

      assert_equal([Set.new, { first: Set[7] }], buckets)
    end

    def test_a_poka_yoke_that_finishes_with_none_running_raises
      error = assert_raises(RuntimeError) { recorder.poka_yoke_finished(:passed) }

      assert_equal(
        "The test runner adapter reported the end of a poka-yoke without reporting its start, " \
          "so pym can't tell which poka-yokes are each red rabbit's controls.",
        error.message
      )
    end

    def test_a_poka_yoke_that_finishes_twice_raises
      during(:first) { nil }

      assert_raises(RuntimeError) { recorder.poka_yoke_finished(:passed) }
    end
  end
end
