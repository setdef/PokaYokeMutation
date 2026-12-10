# frozen_string_literal: true

require_relative "sample"

module PokaYokeMutation
  module Testing
    module IsolationContract
      module Crashes
        include Sample

        def test_a_process_that_exits_after_a_failed_poka_yoke_still_rejects_the_red_rabbit
          assert_rejected_by(:fails_then_exits)
        end

        def test_a_process_that_a_signal_ends_after_a_failed_poka_yoke_still_rejects_the_red_rabbit
          assert_rejected_by(:fails_then_signals)
        end

        def test_a_process_that_exits_before_any_result_is_a_runtime_error
          assert_runtime_error(%i[passes exits], 1, "exited with status 3")
        end

        def test_a_runtime_errors_reason_ends_with_the_end_of_standard_error
          ending = "while #{SampleProject.id(:exits)} ran.\nleaving with status 3"

          assert_runtime_error(%i[passes exits], 1, ending)
        end

        def test_a_poka_yoke_that_calls_exit_is_a_runtime_error
          assert_runtime_error(%i[calls_exit passes], 0, "SystemExit")
        end

        private def assert_rejected_by(name)
          result = isolated_one(SampleProject::HARMLESS, name).to_h

          assert_equal(
            { status: "Rejected", rejected_by: [SampleProject.id(name)] },
            result.slice(:status, :rejected_by)
          )
        end

        private def assert_runtime_error(names, completed, reason)
          result = isolated_one(SampleProject::HARMLESS, *names).to_h

          expected = { status: "RuntimeError", poka_yokes_completed: completed }

          assert_equal(expected, result.slice(*expected.keys))
          assert_includes(result[:status_reason], reason)
        end
      end
    end
  end
end
