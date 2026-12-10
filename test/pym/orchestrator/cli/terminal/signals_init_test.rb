# frozen_string_literal: true

require_relative("../../../../support/signals_run")

module PokaYokeMutation
  # Checks what the first signal does while `pym init` waits for an answer:
  # the command has nothing to clean up, so the signal writes no line about a
  # cleanup, and the command still ends as a signal ends `pym verify`.
  class TerminalSignalsInitTest < Minitest::Test
    parallelize_me!

    include SignalsRun

    QUESTION = "Test runner (minitest or rspec) [minitest]: "
    HANDLED = (%w[INT TERM HUP] & Signal.list.keys).freeze
    private_constant(:QUESTION, :HANDLED)

    # Stands in for a terminal where a person types: the signal comes while the
    # question waits for its answer.
    class Interrupted
      def initialize(trapper, name)
        @trapper = trapper
        @name = name
      end

      def tty?
        true
      end

      def gets
        @trapper.deliver(@name)
      end
    end

    def test_each_signal_ends_the_command_with_its_status_and_says_only_that_the_signal_stopped_it
      HANDLED.each do |name|
        status, err, files = asked(name)

        assert_equal([Signal.list[name] + 128, "#{QUESTION}Stopped by #{name}.\n", []], [status, err, files], name)
      end
    end

    def test_on_a_terminal_the_line_that_says_so_starts_on_a_line_of_its_own
      status, err, files = asked("INT", Terminal.new)

      assert_equal([130, "#{QUESTION}\nStopped by INT.\n", []], [status, err, files])
    end

    def test_the_signal_starts_the_time_of_a_cleanup_that_the_command_does_not_have_and_nothing_more
      limit = Limit.new
      asked("TERM", limit:)

      assert_equal(1, limit.starts)
    end

    private def asked(name, err = StringIO.new, limit: Limit.new)
      trapper = Trapper.new
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "test"))
        signals = Orchestrator::CLI::Terminal::Signals.new(err, trapper:, limit:)
        status = signals.watching do |stderr|
          stdin = Interrupted.new(trapper, name)
          Orchestrator::CLI.call(%w[init], stdin:, stdout: StringIO.new, stderr:, env: {}, root:, signals:)
        end
        [status, err.string, Dir.children(root) - ["test"]]
      end
    end
  end
end
