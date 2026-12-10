# frozen_string_literal: true

require_relative("../../../../support/cli_project")
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks what pym.usage.kdl takes, as the old repository's issue #304 asks
  # (issue 0049): the configuration file as a flag's value and no word for
  # it, the pattern flags with several words, switches with =true and
  # =false, "none" refused in lists, and no -v or -V.
  class UsageCommandLineTest < Minitest::Test
    parallelize_me!

    include CLIProject

    YES_REFUSED = %(pym takes only true or false after --allow-empty=, not "yes". Give --allow-empty=true ) \
      "or --allow-empty=false."
    FILE = "test-runner rspec\n"
    private_constant(:FILE, :YES_REFUSED)

    def refusal(*argv)
      outcome = pym(*argv)

      [outcome.status, outcome.err.delete_suffix(%( Run "pym help verify" for the flags.\n))]
    end

    def config(*argv, **)
      pym("verify", *argv, **).pipeline.config
    end

    def test_config_file_names_the_configuration_file
      configs = [%w[--config-file other.kdl], %w[--config-file=other.kdl]].map do |words|
        config(*words, files: { "other.kdl": FILE })
      end

      assert_equal(%w[rspec rspec], configs.map(&:test_runner))
    end

    def test_a_word_that_is_not_a_flag_is_refused
      assert_equal([2, %(pym verify doesn't take the word "other.json".)], refusal("verify", "other.json"))
    end

    def test_a_word_that_names_a_kdl_file_is_refused_with_the_flag_to_give_it_with
      assert_equal(
        %w[my.kdl My.KDL].map do |word|
          [2, %(pym verify doesn't take the word "#{word}". Give the configuration file as --config-file=#{word}.)]
        end,
        [refusal("verify", "my.kdl"), refusal("verify", "--test-runner", "rspec", "My.KDL")]
      )
    end

    def test_a_pattern_flag_takes_every_word_up_to_the_next_flag
      config = config("--scope", "lib/a.rb", "lib/b.rb", "-c", "2", "-s", "lib/c.rb,lib/d.rb", "lib/e.rb")

      assert_equal([%w[lib/a.rb lib/b.rb lib/c.rb lib/d.rb lib/e.rb], 2], [config.scope, config.concurrency])
    end

    def test_the_test_file_flags_take_several_words_too
      config = config("--minitest.test-files", "test/a_test.rb", "test/b_test.rb", "--rspec.test-files", "spec/a.rb")

      assert_equal(
        [%w[test/a_test.rb test/b_test.rb], %w[spec/a.rb]],
        [config.minitest_test_files, config.rspec_test_files]
      )
    end

    def test_a_switch_takes_true_or_false_after_an_equals_sign
      allowed = %w[--allow-empty=false --allow-empty=true --no-allow-empty].map { |flag| config(flag).allow_empty }

      assert_equal([false, true, false], allowed)
    end

    def test_a_switch_refuses_any_other_value_and_its_no_form_refuses_every_value
      assert_equal(
        [
          [2, YES_REFUSED],
          [2, "The flag --no-allow-empty doesn't take a value."],
        ],
        [refusal("verify", "--allow-empty=yes"), refusal("verify", "--no-allow-empty=true")]
      )
    end

    def test_none_alone_in_reporters_is_the_empty_list_on_the_command_line_and_in_the_file
      assert_equal(
        [[], [], []],
        [
          config("--reporters=none").reporters,
          config("--reporters", "none", "--reporters", "none").reporters,
          config(files: { ".config/pym/config.kdl": "reporters none\n" }).reporters,
        ]
      )
    end

    def test_none_with_other_names_in_reporters_is_refused_in_one_flag_or_over_repeats
      refused = [
        2,
        %(pym takes "none" in the list of --reporters only alone, for no reporters. ) +
          %(Leave it out, or give --reporters=none alone.),
]

      assert_equal(
        [refused, refused],
        [refusal("verify", "--reporters", "json,none"), refusal("verify", "--reporters=none", "--reporters=json")]
      )
    end

    def test_none_is_refused_in_any_other_list
      assert_equal(
        [2, %(pym refuses "none" in the list of --permit. Leave it out, or give --permit="" for an empty list.)],
        refusal("verify", "--permit", "none")
      )
    end

    def test_andon_takes_none
      assert_nil(config("--andon=none").andon)
    end

    def test_v_and_capital_v_are_unknown_flags
      assert_equal(
        [[2, "Unknown flag -v."], [2, "Unknown flag -V."]],
        [refusal("verify", "-v"), refusal("verify", "-V")]
      )
    end
  end
end
