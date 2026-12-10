# frozen_string_literal: true

require_relative("../../../../support/cli_project")
require_relative("../../../../support/usage_spec")
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks that -h and --help both write the long page, which the spec declares
  # with the action help_long, and that the page keeps what the spec's long help
  # says as the spec wrote it.
  class UsageLongHelpTest < Minitest::Test
    parallelize_me!

    include CLIProject

    SPEC = Concurrent::Delay.new { Ferro::UsageLib::Spec.parse_file(UsageSpec::PATH) }
    FLAGS = %w[-h --help].freeze
    private_constant(:SPEC, :FLAGS)

    def test_every_help_flag_of_the_spec_asks_for_the_long_page
      flags = commands(SPEC.value!.cmd).flat_map(&:flags).select { |flag| flag.name == "help" }

      assert_equal([Ferro::UsageLib::SpecFlagAction::HelpLong] * 4, flags.map(&:action))
    end

    def test_h_and_help_write_the_same_page_for_each_command
      pages = [[], %w[verify], %w[init], %w[serve], %w[serve socket]].map do |argv|
        FLAGS.map { |flag| pym(*argv, flag).out }
      end

      assert_equal([true] * pages.size, pages.map { |short, long| !long.empty? && short == long })
    end

    def test_the_page_of_each_command_has_its_long_help
      texts = { [] => SPEC.value!.about_long }
      %w[verify init serve].each { |name| texts[[name]] = command(name).help_long }

      texts.each do |argv, text|
        assert_includes(pym(*argv, "-h").out.split.join(" "), text.split.join(" "), argv.inspect)
      end
    end

    def test_each_paragraph_of_a_long_help_is_one_line_because_the_page_keeps_each_line_break
      texts = [SPEC.value!.about_long, *commands(SPEC.value!.cmd).flat_map { |command| long_helps(command) }]

      broken = texts.select { |text| text.strip.split("\n\n").any? { |paragraph| paragraph.include?("\n") } }

      assert_empty(broken)
    end

    private def command(name)
      SPEC.value!.cmd.subcommands[name]
    end

    private def commands(command)
      [command, *command.subcommands.values.flat_map { |subcommand| commands(subcommand) }]
    end

    private def long_helps(command)
      [command.help_long, *command.flags.map(&:help_long)].compact
    end
  end
end
