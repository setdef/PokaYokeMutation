# frozen_string_literal: true

require_relative("../../../../support/cli_project")
require_relative("../../../../support/usage_spec")
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks the flags that read each command's words from pym.usage.kdl, the
  # Usage spec of the command line, with ferro-usage_lib: the options they
  # read, the words they leave, and the help page. UsageRefusalsTest checks
  # the sentences for words they refuse, and UsageFlagsSpecTest holds the spec
  # to the flags that pym takes.
  class UsageCommandFlagsTest < Minitest::Test
    parallelize_me!

    include CLIProject

    # Command lines of pym verify, and the options that each reads.
    READ = {
      %w[--concurrency 2 --timeout-ms 10 --concurrency 4] => { concurrency: 4, timeoutMS: 10 },
      %w[-c 3 -s lib/a.rb --scope lib/{b,c}.rb,,lib/d.rb] => {
        concurrency: 3, scope: %w[lib/a.rb lib/{b,c}.rb lib/d.rb]
      },
      %w[--allow-empty --no-allow-empty --incremental] => { allowEmpty: false, incremental: true },
      %w[--reporters json --reporters=html,progress --andon none] => { reporters: %w[json html progress], andon: nil },
      %w[--zone.yellow 10 --zone.red=30 --andon 50.5 --timeout-factor 2] => {
        "zone.yellow": 10, "zone.red": 30, andon: 50.5, timeoutFactor: 2
      },
      %w[--test-runner rspec --log-level debug --] => { testRunner: "rspec", logLevel: "debug" },
      %w[--version --test-runner minitest] => { testRunner: "minitest" },
      %w[--permit EqualityOperator,StringLiteral --minitest.test-files test/a_test.rb] => {
        permit: %w[EqualityOperator StringLiteral], "minitest.testFiles": ["test/a_test.rb"]
      },
      %w[--dashboard.base-url https://example.com --dashboard.report-type full] => {
        "dashboard.baseUrl": "https://example.com", "dashboard.reportType": "full"
      },
    }.freeze
    private_constant(:READ)

    def test_each_command_line_reads_into_its_options_and_leaves_no_word
      flags = Orchestrator::CLI::Usage::CommandFlags.verify

      read = READ.keys.map { |words| [flags.parse(words), flags.options.transform_keys(&:to_sym)] }

      assert_equal(READ.values.map { |options| [[], options] }, read)
    end

    def test_no_color_is_given_only_when_the_words_hold_it
      flags = Orchestrator::CLI::Usage::CommandFlags.verify

      given = [%w[--no-color -c 2], %w[-c 2]].map do |words|
        flags.parse(words)
        flags.given?(Orchestrator::CLI::Usage::Flags::NO_COLOR)
      end

      assert_equal([true, false], given)
    end

    def test_a_verification_gets_the_options_of_the_flags
      config = pym("verify", "-c", "2", "--test-runner", "rspec", "--scope", "lib/a.rb", "-s", "lib/b.rb")
        .pipeline.config

      assert_equal([2, "rspec", %w[lib/a.rb lib/b.rb]], [config.concurrency, config.test_runner, config.scope])
    end

    def test_init_reads_its_flags_and_no_input
      flags = Orchestrator::CLI::Usage::CommandFlags.init
      flags.parse(%w[--test-runner rspec --no-input])

      assert_equal([{ testRunner: "rspec" }, true], [flags.options.transform_keys(&:to_sym), flags.given?(Orchestrator::CLI::Usage::Flags::NO_INPUT)])
    end

    def test_a_scope_pattern_that_is_not_utf8_is_kept_as_the_bytes_it_was_given
      outcome = pym("verify", "--scope", "lib/\xFF.rb,lib/b.rb")

      assert_equal([0, ["lib/\xFF.rb".b, "lib/b.rb"]], [outcome.status, outcome.pipeline.config.scope])
    end

    def test_help_in_each_spelling_is_the_page_of_the_spec_for_the_command
      spec = Ferro::UsageLib::Spec.parse_file(UsageSpec::PATH)
      page = Orchestrator::CLI::Usage::HelpPage.new(spec, [spec.cmd.subcommands["verify"]]).to_s

      [%w[verify --help], %w[verify -h], %w[help verify], %w[verify --bogus -hv]].each do |argv|
        assert_equal([0, page, ""], pym(*argv).then { |o| [o.status, o.out, o.err] }, argv.inspect)
      end
    end

    def test_the_version_comes_before_the_flags
      assert_equal([0, "#{VERSION}\n"], pym("verify", "--bogus", "--version").then { |o| [o.status, o.out] })
    end
  end
end
