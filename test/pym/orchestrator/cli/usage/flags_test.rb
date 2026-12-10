# frozen_string_literal: true

require_relative("../../../../support/cli_project")
require "pym/orchestrator/cli/usage/flag_text"

module PokaYokeMutation
  # Checks the flags of `pym verify`: the text each one turns into a value, the
  # value that a flag given twice has, and the errors for a flag the command
  # can't use.
  class UsageFlagsTest < Minitest::Test
    parallelize_me!

    include CLIProject

    FlagText = Orchestrator::CLI::Usage::FlagText
    private_constant(:FlagText)

    def test_a_flag_that_takes_one_value_takes_the_last_one_given
      config = pym("verify", "--concurrency", "2", "--timeout-ms", "10", "--concurrency", "4").pipeline.config

      assert_equal([4, 10], [config.concurrency, config.timeout_ms])
    end

    def test_the_last_of_a_switch_and_its_no_form_wins
      allowed = -> (*flags) { pym("verify", *flags).pipeline.config.allow_empty }

      assert_equal(
        [false, true],
        [allowed.call("--allow-empty", "--no-allow-empty"), allowed.call("--no-allow-empty", "--allow-empty")]
      )
    end

    def test_a_list_flag_adds_to_its_list_each_time_it_is_given
      config = pym("verify", "--reporters", "json", "--reporters", "html,progress").pipeline.config

      assert_equal(%w[json html progress], config.reporters)
    end

    def test_an_unknown_flag_suggests_the_nearest
      outcome = pym("verify", "--test-runnr=rspec")

      assert_equal(
        [2, %(Unknown flag --test-runnr. Did you mean --test-runner? Run "pym help verify" for the flags.\n)],
        [outcome.status, outcome.err]
      )
    end

    def test_an_abbreviation_is_an_unknown_flag
      assert_includes(pym("verify", "--test").err, "Unknown flag --test.")
    end

    def test_the_no_form_of_a_switch_is_suggested
      assert_includes(pym("verify", "--no-allow-emtpy").err, "Did you mean --no-allow-empty?")
    end

    def test_an_unknown_flag_far_from_every_flag_suggests_nothing
      assert_equal(
        %(Unknown flag --zzzzzzzzzzzz. Run "pym help verify" for the flags.\n),
        pym("verify", "--zzzzzzzzzzzz").err
      )
    end

    def test_the_flags_of_strykerjss_names_that_have_lean_names_are_unknown_flags_like_any_other
      flags = %w[-m --mutate --mutator.excluded-mutations --dry-run-timeout-minutes]
      refusals = flags.map { |flag| pym("verify", flag, "1").then { |outcome| [outcome.status, outcome.err] } }

      assert_equal(flags.map { |flag| [2, %(Unknown flag #{flag}. Run "pym help verify" for the flags.\n)] }, refusals)
    end

    def test_a_flag_that_needs_a_value_says_so
      assert_equal(
        %(The flag --test-runner needs a value. Run "pym help verify" for the flags.\n),
        pym("verify", "--test-runner").err
      )
    end

    def test_a_flag_that_takes_no_value_says_so
      assert_equal(
        %(The flag --no-color doesn't take a value. Run "pym help verify" for the flags.\n),
        pym("verify", "--no-color=yes").err
      )
    end

    def test_whole_text_becomes_an_integer_and_decimal_text_a_float
      assert_equal([80, -5, 80.5, 1000.0], %w[80 -5 80.5 1e3].map { |word| FlagText.number(word) })
    end

    def test_other_text_stays_text_for_the_config_check_to_name
      assert_equal(%w[abc 0x10 50% 1_000 NaN], %w[abc 0x10 50% 1_000 NaN].map { |word| FlagText.number(word) })
    end

    def test_none_is_nil_and_any_other_text_is_a_number
      assert_equal([nil, 7], [FlagText.number_or_none("none"), FlagText.number_or_none("7")])
    end

    def test_a_list_splits_at_commas_outside_braces_and_drops_empty_items
      assert_equal(["a", "b/{c,d}/*.rb", "e"], FlagText.list("a,,b/{c,d}/*.rb,e,"))
    end

    def test_an_unmatched_closing_brace_does_not_stop_the_split
      assert_equal(["a}", "b"], FlagText.list("a},b"))
    end

    def test_text_is_itself
      assert_equal("rspec", FlagText.text("rspec"))
    end
  end
end
