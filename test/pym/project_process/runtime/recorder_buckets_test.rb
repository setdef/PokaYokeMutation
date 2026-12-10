# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks what a poka-yoke's bucket keeps: every red rabbit at a site, every
  # red rabbit the poka-yoke reaches, and every attempt of a poka-yoke that
  # starts again. Also checks that the recorder holds its lock while a
  # poka-yoke starts.
  class RecorderBucketsTest < Minitest::Test
    parallelize_me!

    def recorder
      @recorder ||= ProjectProcess::Runtime::Recorder.new
    end

    def during(poka_yoke)
      recorder.poka_yoke_started(poka_yoke)
      yield
      recorder.poka_yoke_finished(:passed)
    end

    def test_every_red_rabbit_at_a_site_lands_in_the_poka_yokes_bucket
      during(:first) { recorder.record([7, 8]) }

      assert_equal({ first: Set[7, 8] }, recorder.poka_yokes)
    end

    def test_a_poka_yoke_keeps_every_red_rabbit_it_reaches
      during(:first) { (1..101).each { |id| recorder.record([id]) } }

      assert_equal(101, recorder.poka_yokes[:first].size)
    end

    # A retry through minitest-retry or rspec-retry starts the same poka-yoke
    # again, and every attempt reached its red rabbits.
    def test_a_poka_yoke_that_starts_again_adds_to_its_bucket
      during(:first) { recorder.record([7]) }
      during(:first) { recorder.record([8]) }

      assert_equal([Set.new, { first: Set[7, 8] }], [recorder.static, recorder.poka_yokes])
    end

    # The recorder calls a test's hash as it adds the test's bucket. This
    # test's hash reads the buckets on the same thread, so the read finds the
    # recorder's lock held, and Ruby raises rather than wait forever. A read
    # from any other thread waits there until the bucket is in place.
    def test_a_read_while_a_poka_yoke_starts_waits_for_the_lock
      recorder = self.recorder
      key = Object.new
      key.define_singleton_method(:hash) { recorder.poka_yokes && super() }

      assert_raises(ThreadError) { recorder.poka_yoke_started(key) }
    end

    # Records +ids+ while this thread holds the recorder's lock, which raises
    # ThreadError unless the hit returns before it takes the lock.
    def record_under_the_lock(ids)
      recorder.instance_variable_get(:@lock).synchronize { recorder.record(ids) }
    end

    def test_a_hit_already_in_the_static_bucket_takes_no_lock
      recorder.record([7, 8])

      assert_nil(record_under_the_lock([8, 7]))
    end

    def test_a_hit_already_in_the_poka_yokes_bucket_takes_no_lock
      recorder.poka_yoke_started(:first)
      recorder.record([7])

      assert_nil(record_under_the_lock([7]))
    end

    def test_a_hit_already_checked_since_a_load_takes_no_lock
      recorder.poka_yoke_started(:first)
      recorder.load_began("/app/lib/invoice.rb")
      recorder.record([7])

      assert_nil(record_under_the_lock([7]))
    end

    def test_a_hit_with_a_red_rabbit_not_yet_in_the_bucket_takes_the_lock
      recorder.record([7])

      assert_raises(ThreadError) { record_under_the_lock([7, 8]) }
    end

    # After a load, the next hit of each red rabbit gets a stack check, so it
    # needs the lock even when the red rabbit is in the bucket already.
    def test_a_hit_due_a_stack_check_takes_the_lock
      recorder.poka_yoke_started(:first)
      recorder.record([7])
      recorder.load_began("/app/lib/invoice.rb")

      assert_raises(ThreadError) { record_under_the_lock([7]) }
    end
  end
end
