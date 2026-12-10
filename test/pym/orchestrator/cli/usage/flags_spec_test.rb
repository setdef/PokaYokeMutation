# frozen_string_literal: true

require_relative("../../../../support/usage_spec")
require "concurrent/delay"
require "pym/orchestrator/cli/information"
require "pym/orchestrator/cli/serve/listen_address"
require "pym/orchestrator/cli/usage/flags"
require "pym/orchestrator/log"
require "pym/project_process/test_runners"

module PokaYokeMutation
  # Holds pym.usage.kdl, the Usage spec of the command line, to what pym takes:
  # its commands, each command's flags with their short flags, values, and
  # --no- forms, which PokaYokeMutation::Orchestrator::CLI::Usage::Flags holds for each option, the
  # defaults that pym gives those flags, and their choices. Usage::CommandFlags reads
  # each flag that takes a value with its Flag, so a flag of the spec without
  # one is a bug.
  class UsageFlagsSpecTest < Minitest::Test
    CLI = Orchestrator::CLI
    Log = Orchestrator::Log
    private_constant(:CLI, :Log)

    parallelize_me!

    SPEC = Concurrent::Delay.new { UsageSpec.read }
    FLAGS = {
      init: [*CLI::Usage::Flags::INIT, CLI::Usage::Flags::NO_INPUT],
      verify: [CLI::Usage::Flags.config_file, *CLI::Usage::Flags::VERIFY, CLI::Usage::Flags::NO_COLOR],
      serve: CLI::Usage::Flags::SERVE,
    }.freeze
    VERIFY_AFTER_SEPARATOR = [["VERIFY_FLAG", "Required", nil]].freeze
    private_constant(:SPEC, :FLAGS, :VERIFY_AFTER_SEPARATOR)

    def test_usage_lint_finds_nothing_in_the_spec
      out, status = Open3.capture2e("usage", "lint", "--warnings-as-errors", UsageSpec::PATH)

      assert_predicate(status, :success?, out)
    end

    def test_the_spec_has_the_commands_that_pym_takes
      commands = CLI::Information::COMMANDS.sort
      _name, _separator, topics = spec.command(:help).arguments.first

      assert_equal([commands, commands], [spec.command_names.sort, topics.sort])
    end

    def test_each_command_has_the_flags_that_pym_takes_for_it
      FLAGS.each do |name, flags|
        taken = [*TakenFlag::BUILT_IN, *TakenFlag.of(flags).map(&:signature)]

        assert_equal(taken, spec.command(name).flags.map(&:signature), "The flags of pym #{name}")
      end
    end

    def test_the_channels_of_serve_take_its_flags_and_those_of_verify_after_the_separator
      channels = spec.command(:serve).subcommands

      assert_equal(
        { socket: [[], VERIFY_AFTER_SEPARATOR], stdio: [[], VERIFY_AFTER_SEPARATOR] },
        channels.transform_values { |channel| [channel.flags, channel.arguments] }
      )
    end

    def test_a_default_in_the_spec_is_the_default_that_pym_gives_the_flag
      FLAGS.each do |name, flags|
        given = TakenFlag.of(flags).to_h { |flag| [flag.name.delete_prefix("--"), flag.default] }
        given["address"] = CLI::Serve::ListenAddress.new(nil).to_s if name == :serve

        assert_equal(given.compact, spec.command(name).defaults, "The defaults of pym #{name}")
      end
    end

    def test_the_choices_in_the_spec_are_those_that_pym_takes
      runners = ProjectProcess::TestRunners::BY_NAME.keys.sort
      declared = %i[init verify].map { |name| spec.command(name).flag("test-runner").choices.sort }

      assert_equal([runners, runners, Log::LEVELS], [*declared, spec.command(:verify).flag("log-level").choices])
    end

    private def spec
      SPEC.value!
    end
  end
end
