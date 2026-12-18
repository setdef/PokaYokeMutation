# frozen_string_literal: true

require_relative("../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/messages"
require "pym/orchestrator/verdict"
require "pym/shared_kernel/generic/processes/ending"

module PokaYokeMutation
  # How a red rabbit test whose red rabbit's code ran past its hit limit gets its status.
  class VerdictHitLimitTest < Minitest::Test
    include ParallelIsolationStandIns

    def judged(finished)
      past = SharedKernel::Protocol::RunMessages::HitLimit.new(hits: 701, limit: 700)
      objects = [{ started: sample_poka_yoke }, { finished: }, { hit_limit: past }, { ended: true }]
      plain = objects.map { |object| JSON.parse(JSON.generate(SharedKernel::Protocol::JsonValue.plain(object))) }
      said = Orchestrator::Isolation::Messages.new(plain)
      ending = SharedKernel::Generic::Processes::Ending.new(
        exit_status: 0, signal: nil, timed_out: false, duration_ms: 12.5, errors: ""
      )
      Orchestrator::Verdict.new(sample_run, said, ending).result
    end

    def test_a_red_rabbit_test_past_its_hit_limit_times_out_whatever_its_poka_yokes_did
      reason = "Your poka-yokes ran this red rabbit's code 701 times, past its hit limit of 700, which is 100 times " \
        "as often as the green rabbit test ran it."
      [sample_result("failed", failure_message: "Hit limit"), sample_result("passed")].each do |finished|
        result = judged(finished)

        assert_equal(["Timeout", reason, []], [result.status, result.status_reason, result.rejected_by])
      end
    end
  end
end
