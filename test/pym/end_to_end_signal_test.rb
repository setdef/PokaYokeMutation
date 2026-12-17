# frozen_string_literal: true

require_relative("../fixtures/polling")
require_relative("../fixtures/pym_paths")
require_relative("../support/folder_removal")
require_relative("../support/locked_gems")
require_relative("../support/run_progress")
require_relative("../support/spawned_process")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "bundler"
require "fileutils"
require "json"
require "pym/shared_kernel/generic/processes/process_group"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # Runs `pym verify` as a user runs it, and stops it as a user does who
  # presses Ctrl-C twice: once while the parent that forks loads the project's
  # tests, which never finish loading, and once while the run gives the parent
  # its grace to end. The second signal ends `pym` at once, though the
  # parent would take its whole grace, and the parent with it. Only the
  # parent that forks has a grace. Where the system has no fork, a console's
  # Ctrl-C stops `pym` and the process that loads the tests, with no grace.
  class EndToEndSignalTest < Minitest::Test
    include WholeRuns

    parallelize_me!

    COMMAND = [*PymPaths::COMMAND, "verify"].freeze
    # Says that the parent is loading, and then never finishes. The parent reads
    # its runs through a LineReader (its one, while it loads the tests, since it
    # has no child yet) from a pipe that nothing writes to until the tests have
    # loaded. The pipe ends once `pym` has closed it, which it does on
    # handling the first signal, and the helper then writes the file `released`,
    # so that the test knows the first signal was handled before it sends the
    # second. The helper raises when the parent has more than one LineReader, so
    # that it never reads a pipe that isn't the parent's runs. Where the system
    # has no fork, no process has such a reader, and nobody reads that file. The
    # helper requires the class itself, by its path, because a process that runs
    # one mode loads only that mode's code, and so has no such class until it is
    # required, and the gem's folder isn't on the project's load path.
    HELPER = <<~RUBY.freeze
      require #{File.join(PymPaths::LIB, 'pym/shared_kernel/generic/processes/line_reader').inspect}
      module PokaYokeMutation
        File.write("loading", Process.pid.to_s)
        readers = ObjectSpace.each_object(SharedKernel::Generic::Processes::LineReader).to_a
        raise("The parent holds \#{readers.size} readers of lines.") if readers.size > 1
        readers.first&.io&.read
        File.write("released", "")
        sleep
      end
    RUBY
    HOST = File.expand_path("../fixtures/console_ctrl_c/pym_host.rb", __dir__)
    STOPS = {
      SharedKernel::Generic::Processes::ProcessGroup::Grouped => :stopped_by_two_signals.to_proc,
      SharedKernel::Generic::Processes::ProcessGroup::Swept => :stopped_by_two_signals.to_proc,
      SharedKernel::Generic::Processes::ProcessGroup::JobHeld => :stopped_by_a_console_ctrl_c.to_proc,
    }.freeze
    private_constant(:COMMAND, :HELPER, :HOST, :STOPS)

    # Where the system has process groups, two signals stop `pym` while its
    # parent that forks loads. Where it has none, a Ctrl-C typed at a console
    # stops it at once, and the process that it started, which loads the
    # project's tests, ends with it. Each system has the stop that its isolation
    # gives.
    def test_ctrl_c_ends_pym_and_the_process_it_started
      in_copy("sample_project") do |root|
        File.write(File.join(root, "test", "test_helper.rb"), HELPER)

        groups = SharedKernel::Generic::Processes::ProcessGroup
        system = groups::SYSTEM.is_a?(groups::JobHeld) ? groups::JobHeld : groups::SYSTEM

        assert_equal(*STOPS[system].call(self, root))
      end
    end

    # The waits for the parent to begin to load and for the first signal to be
    # handled have the bound of the run's progress (see RunProgress). The first
    # signal leaves `pym` in the parent's grace of 10 seconds, so it still
    # runs when the second arrives, and the second ends it at once.
    def stopped_by_two_signals(root)
      temporary = Dir.mktmpdir("pym-signal-")
      environment = command_environment(temporary, LockedGems.environment)
      child = SpawnedProcess.new(Process.spawn(environment, *COMMAND, chdir: root, out: File::NULL, err: File::NULL))
      parent = RunProgress.progressing([root, temporary], "The parent never began to load.") { loading(root) }

      [[true, false, 130, true], [*signalled_twice(child, root, temporary), gone_in_time(parent)]]
    ensure
      # Killing `pym` ends the parent too: the keeper of the parent's group
      # reads the lifeline that `pym` holds, and kills the group once it ends.
      child&.stop
      FolderRemoval.remove(temporary) if temporary
    end

    def stopped_by_a_console_ctrl_c(root)
      command = [*PymPaths::RUBY, HOST, root, *COMMAND]
      environment = Bundler.unbundled_env.merge(LockedGems.environment)
      child = SpawnedProcess.new(Process.spawn(environment, *command, unsetenv_others: true))
      child.wait
      [[130, true, false], JSON.parse(File.read(File.join(root, "outcome")))]
    ensure
      child&.stop
    end

    private def loading(root)
      path = File.join(root, "loading")
      text = File.read(path) if File.exist?(path)
      Integer(text) if text && !text.empty?
    end

    private def signalled_twice(child, root, temporary)
      child.signal(:INT)
      RunProgress.progressing([root, temporary], "The first signal was never handled.") do
        File.exist?(File.join(root, "released"))
      end
      running = child.status.nil?
      child.signal(:INT)
      ended = Polling.within(RunLimits::ENDING_SECONDS) { child.status }
      [running, ended.nil?, ended&.exitstatus]
    end

    private def gone_in_time(pid)
      Polling.within(RunLimits::ENDING_SECONDS) { gone?(pid) }
    end

    # Whether no process has the ID +pid+ any more. The parent's own parent,
    # `pym`, has ended by then, so the system reaps the parent as soon as
    # it ends, and a process that ended isn't left waiting to be reaped.
    private def gone?(pid)
      Process.kill(0, pid)
      false
    rescue Errno::ESRCH
      true
    end
  end
end
