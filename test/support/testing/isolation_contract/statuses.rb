# frozen_string_literal: true

require_relative "sample"

module PokaYokeMutation
  module Testing
    module IsolationContract
      module Statuses
        include Sample

        MANY = [SampleLibrary::REJECTED, 10, 11, 12].freeze
        private_constant(:MANY)

        def test_a_failed_poka_yoke_rejects_the_red_rabbit
          result = isolated_one(SampleLibrary::REJECTED, :value).to_h
          expected = { status: "Rejected", rejected_by: [SampleProject.id(:value)], poka_yokes_completed: 1 }

          assert_equal(expected, result.slice(:status, :rejected_by, :poka_yokes_completed))
          assert_includes(result[:status_reason], "Expected: :original")
        end

        def test_a_run_whose_poka_yokes_all_pass_is_falsely_accepted
          result = isolated_one(SampleProject::HARMLESS, :value, :passes).to_h
          expected = { status: "FalselyAccepted", status_reason: nil, rejected_by: Array(nil), poka_yokes_completed: 2 }

          assert_equal(expected, result.slice(:status, :status_reason, :rejected_by, :poka_yokes_completed))
        end

        def test_runs_whose_red_rabbits_no_switch_holds_run_their_poka_yokes_with_no_red_rabbit_active
          # The pipeline runs the controls of the runs that timed out so, at once.
          results = with_sample do |sample|
            isolated(sample, [sample.run(-1, :value), sample.run(-2, :value)], concurrency: 2)
          end

          assert_equal({ -1 => "FalselyAccepted", -2 => "FalselyAccepted" }, results.transform_values(&:status))
        end

        def test_a_result_has_the_controls_that_its_run_lists
          result = isolated_one(SampleProject::HARMLESS, :value, :passes)

          assert_equal([SampleProject.id(:passes)], result.controls)
        end

        def test_a_run_stops_at_its_first_failed_poka_yoke
          result = isolated_one(SampleLibrary::REJECTED, :passes, :value, :hangs).to_h

          assert_equal({ status: "Rejected", poka_yokes_completed: 2 }, result.slice(:status, :poka_yokes_completed))
        end

        def test_a_run_past_its_time_limit_times_out
          # The limit starts with the test, which hangs, so it ends while the
          # test runs, however long the process took to start.
          result = isolated_one(SampleProject::HARMLESS, :hangs, timeout_ms: 500).to_h
          reason = "Your poka-yokes ran past this red rabbit's time limit of 500 ms, and none of them had failed."
          expected = { status: "Timeout", status_reason: reason }

          assert_equal(expected, result.slice(:status, :status_reason))
        end

        def test_each_run_gives_one_result_with_its_red_rabbit_and_time
          results = with_sample { |sample| isolated(sample, sample.runs(MANY, :passes), concurrency: 2) }

          assert_equal(
            MANY.to_h { |id| [id, true] },
            results.transform_values do |result|
              Float(result.duration_ms).positive?
            end
          )
        end
      end
    end
  end
end
