# frozen_string_literal: true

require_relative("../../support/cli_project")

module PokaYokeMutation
  # Checks what `pym verify` hands the pipeline, and the exit status it gives
  # for each way a run ends.
  class CLIRunTest < Minitest::Test
    parallelize_me!

    include CLIProject

    FILE = %(test-runner rspec\nandon 50\nscope "lib/a.rb"\n)
    EVERY_FLAG = %w[
      --test-runner
      rspec
      -c
      3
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
    private_constant(:FILE, :EVERY_FLAG, :EVERY_FLAG_VALUES)

    def test_a_run_with_no_flags_hands_the_pipeline_the_defaults_and_exits_with_status_zero
      outcome = pym("verify")

      assert_equal([0, "minitest", ""], [outcome.status, outcome.pipeline.config.test_runner, outcome.err])
    end

    # A reporter that the gem doesn't have stops the pipeline that ships before
    # it reads a file, on every system.
    def test_the_pipeline_that_ships_runs_error_proofing_verification_and_checks_what_it_runs_with
      status = nil
      err = StringIO.new
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "test"))
        status = Orchestrator::CLI.call(%w[verify --reporters dots], stdout: StringIO.new, stderr: err, env: {}, root:)
      end

      assert_equal([2, true], [status, err.string.include?('has no reporter named "dots"')])
    end

    def test_each_flag_replaces_its_option
      config = pym("verify", *EVERY_FLAG).pipeline.config

      assert_equal(EVERY_FLAG_VALUES, config.to_h.slice(*EVERY_FLAG_VALUES.keys))
    end

    def test_a_percentage_is_turned_into_a_count_by_the_config_stage
      assert_equal(1, pym("verify", "--concurrency", "1%").pipeline.config.concurrency)
    end

    def test_a_list_flag_splits_at_commas_and_adds_up_over_repeats
      config = pym(
        "verify",
        "-s",
        "lib/a.rb,lib/b.rb",
        "--scope",
        "app/{x,y}/*.rb",
        "--reporters",
        "json"
      ).pipeline.config

      assert_equal([["lib/a.rb", "lib/b.rb", "app/{x,y}/*.rb"], ["json"]], [config.scope, config.reporters])
    end

    def test_a_list_flag_with_empty_text_is_an_empty_list
      assert_empty(pym("verify", "--reporters", "").pipeline.config.reporters)
    end

    {
      "allow-empty": :allow_empty,
      "green-rabbit-test-only": :green_rabbit_test_only,
      "ignore-static": :ignore_static,
    }.each do |option, field|
      define_method(:"test_no_#{field}_turns_the_option_off_over_the_file") do
        files = { ".config/pym/config.kdl": "#{option} #true\n" }

        refute(pym("verify", "--no-#{option}", files:).pipeline.config.public_send(field))
      end
    end

    def test_none_clears_the_andon_that_the_file_sets
      config = pym("verify", "--andon", "none", files: { ".config/pym/config.kdl": FILE }).pipeline.config

      assert_nil(config.andon)
    end

    def test_a_flag_over_the_file_and_the_file_over_the_default
      config = pym("verify", "--test-runner", "minitest", files: { ".config/pym/config.kdl": FILE }).pipeline.config

      assert_equal(["minitest", 50, ["lib/a.rb"]], [config.test_runner, config.andon, config.scope])
    end
  end
end
