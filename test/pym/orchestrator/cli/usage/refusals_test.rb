# frozen_string_literal: true

require "English"
require_relative("../../../../support/cli_project")
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks the sentences with which the flags that pym.usage.kdl declares
  # refuse a command's words, and the refusals of usage-lib that pym has no
  # sentence for.
  class UsageRefusalsTest < Minitest::Test
    parallelize_me!

    include CLIProject

    # A spec with a flag that every command line has to give, and a flag
    # that conflicts with another, whose refusals pym.usage.kdl can't make.
    TINY = <<~KDL
      bin "pym"
      cmd "go" {
        flag "-h --help"
        flag "--a" conflicts="b"
        flag "--b"
        flag "--need <X>" required=#true
        arg "[TOPIC]" { choices "one" "two" }
      }
    KDL
    JOINED_C = "pym can't read a value joined to -c, as in -c4. " +
      %(Give it as the next word, -c 4, or as --concurrency=4. Run "pym help verify" for the flags.\n)
    JOINED_S = "pym can't read a value joined to -s, as in -s=b. " +
      %(Give it as the next word, -s b, or as --scope=b. Run "pym help verify" for the flags.\n)
    private_constant(:TINY, :JOINED_C, :JOINED_S)

    def refusal(*argv)
      outcome = pym(*argv)

      [outcome.status, outcome.err]
    end

    def test_an_unknown_flag_suggests_the_nearest
      assert_equal(
        [2, %(Unknown flag --test-runnr. Did you mean --test-runner? Run "pym help verify" for the flags.\n)],
        refusal("verify", "--test-runnr=rspec")
      )
    end

    def test_a_flag_that_needs_a_value_says_so
      assert_equal(
        [2, %(The flag --test-runner needs a value. Run "pym help verify" for the flags.\n)],
        refusal("verify", "--test-runner")
      )
    end

    def test_a_flag_that_takes_no_value_says_so_for_a_plain_flag_the_no_form_of_a_switch_and_help
      assert_equal(
        %w[--no-color --no-allow-empty --help].map do |flag|
          [2, %(The flag #{flag} doesn't take a value. Run "pym help verify" for the flags.\n)]
        end,
        [
          refusal("verify", "--no-color=yes"),
          refusal("verify", "--no-allow-empty=false"),
          refusal("verify", "--help=1"),
        ]
      )
    end

    def test_a_short_flag_with_its_value_in_the_same_word_says_to_write_them_apart
      assert_equal([[2, JOINED_C], [2, JOINED_S]], [refusal("verify", "-c4"), refusal("verify", "-s=b")])
    end

    def test_a_value_outside_a_flags_choices_names_the_choices
      line = %(--test-runner is "cucumber", but pym takes only "minitest" or "rspec" for it. ) +
        %(Run "pym help verify" for the flags.\n)

      assert_equal([2, line], refusal("verify", "--test-runner", "cucumber"))
    end

    def test_a_value_near_a_choice_suggests_it
      line = %(--test-runner is "minitst", but pym takes only "minitest" or "rspec" for it. ) +
        %(Did you mean "minitest"? Run "pym help verify" for the flags.\n)

      assert_equal([2, line], refusal("verify", "--test-runner", "minitst"))
    end

    def test_a_value_that_is_not_utf8_shows_its_bytes
      line = %(--log-level is "x\\xFF", but pym takes only "trace", "debug", "info", "warn", "error", "fatal", ) +
        %(or "off" for it. Run "pym help verify" for the flags.\n)

      assert_equal([2, line], refusal("verify", "--log-level=x\xFF"))
    end

    def test_a_word_that_the_command_does_not_take_is_named
      assert_equal(
        [2, %(pym init doesn't take the word "x\\xFF". Run "pym help init" for the flags.\n)],
        refusal("init", "x\xFF")
      )
    end

    # What the flags of the command `go` of TINY read from the words, or the
    # message of their refusal.
    def tiny(words)
      need = Orchestrator::CLI::Usage::Flag.new("need", "X", :text)
      Orchestrator::CLI::Usage::CommandFlags.new("go", [need], [], spec: Ferro::UsageLib::Spec.from_str(TINY)).parse(words)
    rescue Orchestrator::CLI::Mistake
      $ERROR_INFO.message
    end

    def test_a_refusal_that_pym_has_no_sentence_for_is_usage_libs
      assert_equal(
        [
          "Missing required flag: --need <need>",
          "Invalid flag `--a`: conflicts with b",
          "Invalid choice for arg TOPIC: three, expected one of one, two",
          ["one"],
        ],
        [[], %w[--a --b --need 1], %w[--need 1 three], %w[--need 1 one]].map { |words| tiny(words) }
      )
    end
  end
end
