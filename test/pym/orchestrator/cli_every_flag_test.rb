# frozen_string_literal: true

require_relative("../../support/cli_project")

module PokaYokeMutation
  # Checks that `pym verify` hands the pipeline the value of each flag that
  # gives an option, in place of the option's default.
  class CLIEveryFlagTest < Minitest::Test
    parallelize_me!

    include CLIProject

    EVERY_FLAG = %w[
      --test-runner
      rspec
      -c
      3
      --max-test-runner-reuse
      4
      --zone.yellow=10
      --zone.red
      30
      --andon
      25
      --timeout-ms
      2500
      --timeout-factor
      2
      --green-rabbit-test-timeout-minutes
      0.5
      --green-rabbit-test-only
      --ignore-static
      --allow-empty
      --incremental
      --force
      --permit
      BooleanLiteral
      --log-level
      error
    ].freeze
    EVERY_FLAG_VALUES = {
      test_runner: "rspec",
      concurrency: 3,
      max_test_runner_reuse: 4,
      zone_yellow: 10,
      zone_red: 30,
      andon: 25,
      timeout_ms: 2500,
      timeout_factor: 2.0,
      green_rabbit_test_timeout_minutes: 0.5,
      green_rabbit_test_only: true,
      ignore_static: true,
      allow_empty: true,
      incremental: true,
      force: true,
      permit: ["BooleanLiteral"],
      log_level: "error",
    }.freeze
    private_constant(:EVERY_FLAG, :EVERY_FLAG_VALUES)

    def test_each_flag_replaces_its_option
      config = pym("verify", *EVERY_FLAG).pipeline.config

      assert_equal(EVERY_FLAG_VALUES, config.to_h.slice(*EVERY_FLAG_VALUES.keys))
    end
  end
end
