# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative("../../fixtures/pym_paths")
require_relative("../../support/child_run")
require_relative("../../support/test_addresses")
require_relative("../../test_helper")

# Checks that a signal that reaches a real `pym serve socket`, while it
# waits for a client, ends it with 128 plus the signal's number. The process
# signals itself once the line that says where it listens is written, so that
# the test needs no second process to deliver the signal.
class CLISignalServeSocketTest < Minitest::Test
  parallelize_me!

  SCRIPT = <<~RUBY
    require "pym/orchestrator/cli"
    require "stringio"
    module PokaYokeMutation
      class Telling < StringIO
        def flush
          super
          Thread.new do
            sleep(0.2)
            Process.kill(ARGV.first, Process.pid)
          end
        end
      end
      stderr = Telling.new
      signals = Orchestrator::CLI::Terminal::Signals.system
      words = ["serve", "socket", "--port", "0", "--address", ARGV.last]
      status = signals.watching { Orchestrator::CLI.call(words, stderr:, signals:, root: Dir.pwd) }
      $stdout.write(stderr.string)
      exit(status)
    end
  RUBY
  TELL = "Stopping (%<name>s): ending the verification of a request, if one is going, and deleting its " \
    "temporary files. %<again>s to leave the files.\n"
  private_constant(:SCRIPT, :TELL)

  def test_terminate_ends_the_wait_for_a_client_as_a_shell_reports_it
    status, out, err = signalled("TERM")

    assert_equal(
      [143, "Stopped by TERM.\n", told("TERM", "Send TERM again"), true],
      [status, out.lines.last, err, listened?(out)]
    )
  end

  def test_interrupt_ends_the_wait_for_a_client_as_a_shell_reports_ctrl_c
    status, out, err = signalled("INT")

    assert_equal(
      [130, "Stopped by INT.\n", told("INT", "Press Ctrl-C again"), true],
      [status, out.lines.last, err, listened?(out)]
    )
  end

  private def told(name, again)
    format(TELL, name:, again:)
  end

  private def listened?(out)
    out.start_with?("Listening on #{TestAddresses::LOOPBACK}:")
  end

  private def signalled(name)
    Dir.mktmpdir do |root|
      FileUtils.mkdir_p(File.join(root, "test"))
      command = [*PymPaths::RUBY, "-e", SCRIPT, name, TestAddresses::LOOPBACK]
      out, err, status = ChildRun.capture3(*command, chdir: root)
      [status.exitstatus, out, err]
    end
  end
end
