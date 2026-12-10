# frozen_string_literal: true

require_relative("../../../../support/cli_project")

module PokaYokeMutation
  # Checks the refusals of the words that follow `pym serve`.
  class UsageServeRefusalsTest < Minitest::Test
    parallelize_me!

    include CLIProject

    def refusal(*argv)
      outcome = pym(*argv)

      [outcome.status, outcome.err]
    end

    def test_serve_reads_its_channel_and_the_flags_of_verify_after_the_separator
      lines = [%w[serve socket 4242], %w[serve stdio -- --concurency 2], %w[serve pipe]]
      outcomes = lines.map { |argv| refusal(*argv) }

      assert_equal(
        [
          "The port of pym serve socket goes after --port, as in pym serve socket --port 4242.",
          "Unknown flag --concurency. Did you mean --concurrency?",
          %(pym serve doesn't take the word "pipe". Give stdio or socket.),
        ].map { |line| [2, %(#{line} Run "pym help serve" for the flags.\n)] },
        outcomes
      )
    end

    def test_a_word_after_the_separator_of_serve_is_refused_for_pym_serve_not_pym_verify
      line = %(pym serve doesn't take the word "x.kdl". Run "pym help serve" for the flags.\n)

      assert_equal([2, line], refusal("serve", "stdio", "--", "x.kdl"))
    end
  end
end
