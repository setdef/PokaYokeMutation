# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/process_control/deferred"

module PokaYokeMutation
  # What a step that defers signals does with one that arrives in it.
  class DeferredTest < Minitest::Test
    Deferred = Orchestrator::ProcessControl::Deferred
    private_constant(:Deferred)

    parallelize_me!

    def test_a_signal_waits_until_the_step_has_ended
      steps = []
      begin
        Deferred.signals do
          Thread.current.raise(Interrupt)
          steps << :ended
        end
      rescue Interrupt
        steps << :interrupted
      end

      assert_equal(%i[ended interrupted], steps)
    end

    def test_the_step_returns_what_its_block_returns
      assert_equal(:value, Deferred.signals { :value })
    end

    def test_an_error_the_step_raises_reaches_the_caller_unchanged
      assert_raises(ThreadError) { Deferred.signals { raise(ThreadError) } }
    end

    def test_a_signal_deferred_before_a_wait_that_lifts_the_deferral_ends_the_wait_as_it_starts
      steps = []
      assert_raises(Interrupt) do
        Deferred.signals do
          Thread.current.raise(Interrupt)
          steps << :deferred
          Deferred.lifted { sleep(5).then { steps << :waited } }
        end
      end

      assert_equal([:deferred], steps)
    end

    def test_a_wait_that_lifts_the_deferral_returns_what_its_block_returns
      assert_equal(:value, Deferred.signals { Deferred.lifted { :value } })
    end
  end
end
