# frozen_string_literal: true

require "fileutils"
require "rbconfig"
require "tmpdir"
require_relative("../../fixtures/pym_paths")
require_relative("../../support/child_run")
require_relative("../../test_helper")

# Checks that a signal that reaches a real process, while the pipeline runs,
# ends it with 128 plus the signal's number. The process signals itself, so
# the test needs no second process to deliver the signal.
class CLISignalTest < Minitest::Test
  parallelize_me!

  SCRIPT = <<~RUBY
    require "pym/orchestrator/cli"
    module PokaYokeMutation
      pipeline = Object.new
      pipeline.define_singleton_method(:call) do |*, **|
        Process.kill(ARGV.first, Process.pid)
        sleep
      end
      exit(Orchestrator::CLI.call(["verify"], pipeline:, root: Dir.pwd))
    end
  RUBY
  # The same, with the signals trapped as the executable traps them, and a
  # cleanup that writes after the signal.
  TRAPPED = <<~RUBY
    require "pym/orchestrator/cli"
    module PokaYokeMutation
      pipeline = Object.new
      pipeline.define_singleton_method(:call) do |*, **|
        Process.kill(ARGV.first, Process.pid)
        sleep
      ensure
        $stderr.puts("cleaned")
      end
      signals = Orchestrator::CLI::Terminal::Signals.system
      exit(signals.watching { |stderr| Orchestrator::CLI.call(["verify"], stderr:, pipeline:, root: Dir.pwd, signals:) })
    end
  RUBY
  # The same, for `pym init`, which a signal reaches while it waits for an
  # answer, and which has nothing to clean up.
  ASKING = <<~RUBY
    require "pym/orchestrator/cli"
    module PokaYokeMutation
      stdin = Object.new
      def stdin.tty? = true
      stdin.define_singleton_method(:gets) do
        Process.kill(ARGV.first, Process.pid)
        sleep
      end
      signals = Orchestrator::CLI::Terminal::Signals.system
      exit(signals.watching { |stderr| Orchestrator::CLI.call(["init"], stdin:, stderr:, root: Dir.pwd, signals:) })
    end
  RUBY
  QUESTION = "Test runner (minitest or rspec) [minitest]: "
  TELL = "ending the verification's processes and deleting its temporary files."
  private_constant(:SCRIPT, :TRAPPED, :ASKING, :QUESTION, :TELL)

  def test_terminate_ends_the_run_as_a_shell_reports_it
    assert_equal([143, "Stopped by TERM.\n"], signalled("TERM"))
  end

  def test_interrupt_ends_the_run_as_a_shell_reports_ctrl_c
    assert_equal([130, "Stopped by INT.\n"], signalled("INT"))
  end

  def test_a_trapped_terminate_signal_is_told_before_the_cleanup_and_ends_the_run_as_a_shell_reports_it
    lines = "Stopping (TERM): #{TELL} Send TERM again to leave the files.\ncleaned\nStopped by TERM.\n"

    assert_equal([143, lines], signalled("TERM", TRAPPED))
  end

  def test_a_trapped_interrupt_is_told_before_the_cleanup_and_ends_the_run_as_a_shell_reports_ctrl_c
    lines = "Stopping (INT): #{TELL} Press Ctrl-C again to leave the files.\ncleaned\nStopped by INT.\n"

    assert_equal([130, lines], signalled("INT", TRAPPED))
  end

  def test_a_signal_at_a_question_of_init_is_told_by_the_line_that_says_which_signal_stopped_it_alone
    assert_equal([143, "#{QUESTION}Stopped by TERM.\n"], signalled("TERM", ASKING))
    assert_equal([130, "#{QUESTION}Stopped by INT.\n"], signalled("INT", ASKING))
  end

  private def signalled(name, script = SCRIPT)
    Dir.mktmpdir do |root|
      FileUtils.mkdir_p(File.join(root, "test"))
      _out, err, status = ChildRun.capture3(*PymPaths::RUBY, "-e", script, name, chdir: root)
      [status.exitstatus, err]
    end
  end
end
